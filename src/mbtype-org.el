;;; mbtype-org.el --- Org typography for MBType -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Bingshan Chang

;; Author: Bingshan Chang <chang@bingshan.org>
;; Keywords: faces, outlines

;; This file is not part of GNU Emacs.

;; This file is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published
;; by the Free Software Foundation, either version 3 of the License,
;; or (at your option) any later version.

;; This file is distributed in the hope that it will be useful, but
;; WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
;; General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this file.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Enable `mbtype-org-mode' in Org buffers to apply MBType category
;; typography to Org headings, prose, emphasis, quotes, inline code,
;; source blocks, plain text tables, and tags.  All changes are
;; buffer-local and reversible.

;;; Code:

(require 'cl-lib)
(require 'face-remap)
(require 'mbtype)

(defgroup mbtype-org nil
  "Org buffer typography for MBType."
  :group 'mbtype
  :prefix "mbtype-org-")

(defcustom mbtype-org-prose t
  "Non-nil means `mbtype-org-mode' enables `mbtype-prose-mode'.
When `mbtype-prose-mode' is already active in the buffer,
`mbtype-org-mode' preserves it instead of duplicating remappings.
Set to nil to keep Org body text in Monospace while still mapping
Org headings, quotes, code, tables, and tags."
  :type 'boolean
  :group 'mbtype-org)

(defcustom mbtype-org-face-alist
  '((org-document-title . sans)
    (org-document-info . serif)
    (org-document-info-keyword . monospace)
    (org-level-1 . sans)
    (org-level-2 . sans)
    (org-level-3 . sans)
    (org-level-4 . sans)
    (org-level-5 . sans)
    (org-level-6 . sans)
    (org-level-7 . sans)
    (org-level-8 . sans)
    (org-tag . caps)
    (org-todo . caps)
    (org-done . caps)
    (org-priority . caps)
    (org-code . monospace)
    (org-verbatim . monospace)
    (org-block . monospace)
    (org-table . monospace)
    (org-formula . monospace)
    (org-checkbox . monospace)
    (org-meta-line . monospace)
    (org-block-begin-line . monospace)
    (org-block-end-line . monospace)
    (org-drawer . monospace)
    (org-special-keyword . monospace)
    (org-property-value . monospace)
    (org-date . monospace)
    (org-hide . monospace)
    (org-indent . monospace)
    (org-quote . serif)
    (org-verse . serif))
  "Alist mapping Org face symbols to MBType categories.
Each entry is (FACE . CATEGORY), where CATEGORY is `monospace',
`sans', `serif', or `caps'.  Set to nil to skip Org face remappings."
  :type mbtype--face-alist-type
  :group 'mbtype-org)

(defvar mbtype-org--mono-context-faces
  '(org-table org-block org-code org-verbatim)
  "Org faces whose emphasized text must remain Monospace.")

(defvar mbtype-org--emphasis-keywords
  '((mbtype-org--fontify-emphasis))
  "Font-lock keyword keeping Org table/block emphasis Monospace.")

(defvar-local mbtype-org--cookies nil
  "Face-remapping cookies owned by `mbtype-org-mode'.")

(defvar-local mbtype-org--enabled-prose nil
  "Non-nil if `mbtype-org-mode' enabled `mbtype-prose-mode'.")

(defvar-local mbtype-org--applied-prose 'unset
  "Last boolean value of `mbtype-org-prose' applied in this buffer.")

(defvar-local mbtype-org--keywords-installed nil
  "Non-nil while `mbtype-org-mode' owns emphasis font-lock keywords.")

(defvar mbtype-org-mode)

(defun mbtype-org--mono-emphasis-style (faces frame)
  "Return emphasis style needed for FACES in a monospace context.
Check both explicit emphasis faces and inherited weight or slant
from syntax-highlight faces on FRAME."
  (let (bold italic)
    (dolist (face faces)
      (unless (memq face mbtype-org--mono-context-faces)
        (let ((style (cond
                      ((eq face 'bold-italic) 'bold-italic)
                      ((eq face 'bold) 'bold)
                      ((eq face 'italic) 'italic)
                      (t (mbtype-face-style face frame)))))
          (when (memq style '(bold bold-italic))
            (setq bold t))
          (when (memq style '(italic bold-italic))
            (setq italic t)))))
    (cond
     ((and bold italic) 'bold-italic)
     (italic 'italic)
     (bold 'bold))))

(defun mbtype-org--merge-styles (a b)
  "Combine MBType emphasis styles A and B."
  (let ((bold (or (memq a '(bold bold-italic))
                  (memq b '(bold bold-italic))))
        (italic (or (memq a '(italic bold-italic))
                    (memq b '(italic bold-italic)))))
    (cond
     ((and bold italic) 'bold-italic)
     (italic 'italic)
     (bold 'bold)
     (t 'regular))))

(defun mbtype-org--explicit-emphasis-style (faces)
  "Return explicit emphasis style from `bold'/`italic' in FACES."
  (let ((bold (or (memq 'bold faces) (memq 'bold-italic faces)))
        (italic (or (memq 'italic faces) (memq 'bold-italic faces))))
    (cond
     ((and bold italic) 'bold-italic)
     (italic 'italic)
     (bold 'bold))))

(defun mbtype-org--fontify-emphasis (limit)
  "Adjust emphasized faces in Org tables, blocks, headings, and prose.
Fontify up to LIMIT: keep emphasized text inside monospace Org tables
and blocks on Monospace (including syntax faces that inherit weight or
slant), keep emphasized text inside mapped Org elements on their
configured category while preserving the enclosing face's style, and
promote nested bold-italic text to the active body category."
  (let ((pos (point))
        (frame (selected-frame))
        (prose (bound-and-true-p mbtype-prose-mode)))
    (while (< pos limit)
      (let* ((next (or (next-single-property-change pos 'face nil
                                                    limit)
                       limit))
             (face (get-text-property pos 'face))
             (flat (and face (mbtype--flatten-faces face))))
        (when flat
          (let* ((mono (cl-some
                        (lambda (item)
                          (and (memq item
                                     mbtype-org--mono-context-faces)
                               (eq (alist-get item
                                              mbtype-org-face-alist)
                                   'monospace)))
                        flat))
                 (mono-style (and mono
                                  (mbtype-org--mono-emphasis-style
                                   flat frame)))
                 (other-entry
                  (and (not mono)
                       (cl-some
                        (lambda (item)
                          (assq item mbtype-org-face-alist))
                        flat)))
                 (other-cat (cdr other-entry))
                 (explicit
                  (and other-entry
                       (mbtype-org--explicit-emphasis-style flat)))
                 (other-style
                  (and explicit
                       (mbtype-org--merge-styles
                        (mbtype-face-style (car other-entry) frame)
                        explicit)))
                 (nested-bi
                  (and (memq 'bold flat) (memq 'italic flat)
                       (not (memq 'bold-italic flat))))
                 (target
                  (cond
                   (mono-style
                    (mbtype-category-face 'monospace mono-style))
                   ((and other-style
                         (or (not (and prose (eq other-cat 'serif)))
                             (not (eq other-style explicit))
                             nested-bi))
                    (mbtype-category-face other-cat other-style))
                   ((and (not mono) (not other-entry) nested-bi)
                    (mbtype-category-face
                     (if prose 'serif 'monospace) 'bold-italic)))))
            (when (and target (not (memq target flat)))
              (font-lock-prepend-text-property pos next 'face
                                               target))))
        (setq pos next))))
  nil)

(defun mbtype-org--remove-cookies ()
  "Remove face-remapping cookies owned by `mbtype-org-mode'."
  (mapc #'face-remap-remove-relative mbtype-org--cookies)
  (setq mbtype-org--cookies nil))

(defun mbtype-org--remove-keywords ()
  "Remove emphasis font-lock keywords owned by `mbtype-org-mode'."
  (when mbtype-org--keywords-installed
    (font-lock-remove-keywords nil mbtype-org--emphasis-keywords)
    (setq mbtype-org--keywords-installed nil)
    (when (bound-and-true-p font-lock-mode)
      (font-lock-flush))))

(defun mbtype-org--install-keywords ()
  "Install Org emphasis font-lock keywords in the current buffer."
  (unless mbtype-org--keywords-installed
    (font-lock-add-keywords nil mbtype-org--emphasis-keywords 'append)
    (setq mbtype-org--keywords-installed t)
    (when (bound-and-true-p font-lock-mode)
      (font-lock-flush))))

(defun mbtype-org--active-buffers ()
  "Return live buffers with `mbtype-org-mode' enabled."
  (cl-remove-if-not
   (lambda (buffer)
     (buffer-local-value 'mbtype-org-mode buffer))
   (buffer-list)))

(defun mbtype-org--on-prose-change ()
  "Re-fontify Org emphasis when `mbtype-prose-mode' changes."
  (unless (bound-and-true-p mbtype-prose-mode)
    (setq mbtype-org--enabled-prose nil))
  (when (bound-and-true-p font-lock-mode)
    (font-lock-flush)))

(defun mbtype-org--sync-prose ()
  "Reconcile `mbtype-prose-mode' with `mbtype-org-prose' in buffer."
  (let ((desired (not (null mbtype-org-prose))))
    (unless (eq desired mbtype-org--applied-prose)
      (setq mbtype-org--applied-prose desired)
      (cond
       ((and desired (not (bound-and-true-p mbtype-prose-mode)))
        (mbtype-prose-mode 1)
        (setq mbtype-org--enabled-prose t))
       ((and (not desired) mbtype-org--enabled-prose)
        (setq mbtype-org--enabled-prose nil)
        (when (bound-and-true-p mbtype-prose-mode)
          (mbtype-prose-mode -1)))))))

(defun mbtype-org--apply-buffer ()
  "Apply Org face remappings and emphasis rules in current buffer."
  (unless (mbtype--valid-face-alist-p mbtype-org-face-alist)
    (user-error "Invalid Org face category mapping"))
  (mbtype-org--remove-cookies)
  (setq mbtype-org--cookies
        (mbtype-remap-faces mbtype-org-face-alist))
  (mbtype-org--sync-prose)
  (mbtype-org--install-keywords))

(defun mbtype-org--refresh-buffers ()
  "Reconcile active `mbtype-org-mode' buffers after MBType refresh."
  (let ((buffers (mbtype-org--active-buffers)))
    (if (null buffers)
        (remove-hook 'mbtype-after-refresh-hook
                     #'mbtype-org--refresh-buffers)
      (dolist (buffer buffers)
        (with-current-buffer buffer
          (mbtype-org--apply-buffer)
          (when (bound-and-true-p font-lock-mode)
            (font-lock-flush)))))))

(defun mbtype-org--disable ()
  "Disable `mbtype-org-mode' cleanly in the current buffer."
  (remove-hook 'mbtype-prose-mode-hook
               #'mbtype-org--on-prose-change t)
  (setq mbtype-org--applied-prose 'unset)
  (mbtype-org--remove-keywords)
  (mbtype-org--remove-cookies)
  (when mbtype-org--enabled-prose
    (setq mbtype-org--enabled-prose nil)
    (when (bound-and-true-p mbtype-prose-mode)
      (mbtype-prose-mode -1)))
  (unless (mbtype-org--active-buffers)
    (remove-hook 'mbtype-after-refresh-hook
                 #'mbtype-org--refresh-buffers)))

;;;###autoload
(define-minor-mode mbtype-org-mode
  "Use MBType typography for Org elements in the current buffer.
Remap Org headings to Sans, quotes and optional body prose to Serif,
inline code, source blocks, and plain text tables to Monospace, and
tags and task keywords to Caps.  Keep emphasized text inside tables
and blocks on Monospace.  Disabling restores only this buffer."
  :group 'mbtype-org
  (if (not mbtype-org-mode)
      (mbtype-org--disable)
    (condition-case error
        (progn
          (mbtype-org--apply-buffer)
          (add-hook 'mbtype-prose-mode-hook
                    #'mbtype-org--on-prose-change nil t)
          (add-hook 'mbtype-after-refresh-hook
                    #'mbtype-org--refresh-buffers))
      ((error quit)
       (setq mbtype-org-mode nil)
       (mbtype-org--disable)
       (signal (car error) (cdr error))))))

(provide 'mbtype-org)
;;; mbtype-org.el ends here

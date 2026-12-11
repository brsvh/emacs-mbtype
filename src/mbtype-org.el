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
  :type '(alist :key-type (symbol :tag "Face")
                :value-type (choice (const :tag "Monospace" monospace)
                                    (const :tag "Sans" sans)
                                    (const :tag "Serif" serif)
                                    (const :tag "Caps" caps)))
  :group 'mbtype-org)

(defvar mbtype-org--categories '(monospace sans serif caps)
  "Supported MBType category symbols for Org face remapping.")

(defvar mbtype-org--scaled-faces
  '(org-code org-verbatim org-block org-table org-formula)
  "Org monospace faces kept proportional to prose text height.")

(defvar mbtype-org--mono-context-faces
  '(org-table org-block org-code org-verbatim)
  "Org faces whose emphasized text must remain Monospace.")

(defvar mbtype-org--bold-weights
  '(semi-bold semibold demi-bold demibold bold
              extra-bold extrabold ultra-bold ultrabold black heavy)
  "Face weights treated as bold when matching Org face styles.")

(defvar mbtype-org--italic-slants
  '(italic oblique reverse-italic reverse-oblique)
  "Face slants treated as italic when matching Org face styles.")

(defvar mbtype-org--emphasis-keywords
  '((mbtype-org--fontify-emphasis))
  "Font-lock keyword keeping Org table/block emphasis Monospace.")

(defvar-local mbtype-org--cookies nil
  "Face-remapping cookies owned by `mbtype-org-mode'.")

(defvar-local mbtype-org--enabled-prose nil
  "Non-nil if `mbtype-org-mode' enabled `mbtype-prose-mode'.")

(defvar-local mbtype-org--keywords-installed nil
  "Non-nil while `mbtype-org-mode' owns emphasis font-lock keywords.")

(defvar mbtype-org-mode)

(defun mbtype-org--validate-options ()
  "Check Org typography options before changing buffer state."
  (unless (and (proper-list-p mbtype-org-face-alist)
               (cl-every (lambda (entry)
                           (and (consp entry)
                                (symbolp (car entry))
                                (not (booleanp (car entry)))
                                (memq (cdr entry)
                                      mbtype-org--categories)))
                         mbtype-org-face-alist))
    (user-error "Invalid Org face category mapping")))

(defun mbtype-org--face-style (face frame)
  "Return the MBType style symbol matching FACE on FRAME."
  (if (not (facep face))
      'regular
    (let* ((weight (face-attribute face :weight frame t))
           (slant (face-attribute face :slant frame t))
           (bold (memq weight mbtype-org--bold-weights))
           (italic (memq slant mbtype-org--italic-slants)))
      (cond
       ((and bold italic) 'bold-italic)
       (bold 'bold)
       (italic 'italic)
       (t 'regular)))))

(defun mbtype-org--flatten-face (face)
  "Return a flat list of face symbols referenced by FACE."
  (cond
   ((null face) nil)
   ((symbolp face) (list face))
   ((and (consp face) (keywordp (car face))) nil)
   ((listp face)
    (apply #'append (mapcar #'mbtype-org--flatten-face face)))))

(defun mbtype-org--mono-emphasis-style (faces frame)
  "Return emphasis style needed for FACES in a monospace context.
Check both explicit emphasis faces and inherited weight or slant
from syntax-highlight faces on FRAME."
  (let ((bold nil)
        (italic nil))
    (dolist (face faces)
      (unless (memq face mbtype-org--mono-context-faces)
        (let ((style (cond
                      ((eq face 'bold-italic) 'bold-italic)
                      ((eq face 'bold) 'bold)
                      ((eq face 'italic) 'italic)
                      (t (mbtype-org--face-style face frame)))))
          (when (memq style '(bold bold-italic))
            (setq bold t))
          (when (memq style '(italic bold-italic))
            (setq italic t)))))
    (cond
     ((and bold italic) 'bold-italic)
     (italic 'italic)
     (bold 'bold))))

(defun mbtype-org--fontify-emphasis (limit)
  "Adjust emphasized faces in Org tables, blocks, and prose to LIMIT.
Keep emphasized text inside Org tables and blocks on Monospace
category faces, including syntax faces that inherit `bold' or
`italic', and promote nested bold-italic prose to Serif bold-italic."
  (let ((pos (point))
        (frame (selected-frame)))
    (while (< pos limit)
      (let* ((next (or (next-single-property-change pos 'face nil
                                                    limit)
                       limit))
             (face (get-text-property pos 'face))
             (flat (and face (mbtype-org--flatten-face face))))
        (when flat
          (let* ((mono (cl-some
                        (lambda (item)
                          (memq item mbtype-org--mono-context-faces))
                        flat))
                 (mono-style (and mono
                                  (mbtype-org--mono-emphasis-style
                                   flat frame)))
                 (bold (or (memq 'bold flat)
                           (memq 'bold-italic flat)))
                 (italic (or (memq 'italic flat)
                             (memq 'bold-italic flat)))
                 (target
                  (cond
                   (mono-style
                    (mbtype-category-face 'monospace mono-style))
                   ((and (not mono) bold italic
                         (bound-and-true-p mbtype-prose-mode)
                         (not (memq 'bold-italic flat)))
                    (mbtype-category-face 'serif 'bold-italic)))))
            (when (and target (not (memq target flat)))
              (font-lock-prepend-text-property pos next 'face
                                               target))))
        (setq pos next))))
  nil)

(defun mbtype-org--remove-cookies ()
  "Remove face-remapping cookies owned by `mbtype-org-mode'."
  (dolist (cookie mbtype-org--cookies)
    (face-remap-remove-relative cookie))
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

(defun mbtype-org--sync-prose ()
  "Reconcile `mbtype-prose-mode' with `mbtype-org-prose' in buffer."
  (cond
   ((and mbtype-org-prose
         (not (bound-and-true-p mbtype-prose-mode)))
    (mbtype-prose-mode 1)
    (setq mbtype-org--enabled-prose t))
   ((and (not mbtype-org-prose) mbtype-org--enabled-prose)
    (setq mbtype-org--enabled-prose nil)
    (when (bound-and-true-p mbtype-prose-mode)
      (mbtype-prose-mode -1)))))

(defun mbtype-org--apply-buffer ()
  "Apply Org face remappings and emphasis rules in current buffer."
  (mbtype-org--validate-options)
  (mbtype-org--sync-prose)
  (mbtype-org--remove-cookies)
  (let ((frame (selected-frame))
        (seen nil)
        (cookies nil))
    (dolist (entry mbtype-org-face-alist)
      (let ((face (car entry))
            (category (cdr entry)))
        (unless (memq face seen)
          (push face seen)
          (let* ((style (mbtype-org--face-style face frame))
                 (own-face (mbtype-category-face category style)))
            (push (if (and (eq category 'monospace)
                           (memq face mbtype-org--scaled-faces))
                      (face-remap-add-relative face own-face
                                               '(:height 1.0))
                    (face-remap-add-relative face own-face))
                  cookies)))))
    (setq mbtype-org--cookies (nreverse cookies)))
  (mbtype-org--install-keywords))

(defun mbtype-org--refresh-buffers ()
  "Reconcile active `mbtype-org-mode' buffers after MBType refresh."
  (let ((buffers (mbtype-org--active-buffers)))
    (if (null buffers)
        (remove-hook 'mbtype-after-refresh-hook
                     #'mbtype-org--refresh-buffers)
      (dolist (buffer buffers)
        (with-current-buffer buffer
          (mbtype-org--apply-buffer))))))

(defun mbtype-org--disable ()
  "Disable `mbtype-org-mode' cleanly in the current buffer."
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
          (add-hook 'mbtype-after-refresh-hook
                    #'mbtype-org--refresh-buffers))
      ((error quit)
       (setq mbtype-org-mode nil)
       (mbtype-org--disable)
       (signal (car error) (cdr error))))))

(provide 'mbtype-org)
;;; mbtype-org.el ends here

;;; mbtype-org-modern.el --- org-modern adapter for MBType -*- lexical-binding: t; -*-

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

;; Enable `mbtype-org-modern-mode' to map `org-modern' tags, task
;; keywords, timestamps, progress bars, and block labels to MBType
;; categories while preserving box decoration, relative label heights,
;; and `org-modern-symbol' glyphs.  Safe when `org-modern' is absent
;; or loaded later.
;;
;; When active, `mbtype-org-modern-mode' also applies two visual
;; adjustments for `org-modern' badges:
;;
;; 1. In `org-mode' buffers with `org-modern-mode', vertically center
;;    keyword, priority, and tag badges inside Org heading lines using
;;    real heading and badge font metrics so smaller or all-caps
;;    badges do not sit pinned to the baseline of taller headings.
;; 2. In `org-modern' and `org-modern-agenda' buffers with `hl-line'
;;    enabled, preserve each badge's background color above the
;;    `hl-line' overlay and blend `org-modern-label' box borders into
;;    the active `hl-line' background.
;;
;; Note that `org-modern-todo-faces' and `org-modern-priority-faces'
;; wrap custom face specifications in `(FACE org-modern-label)'.
;; Inheriting `org-modern-todo', `org-modern-done', or
;; `org-modern-priority' there applies `org-modern-label's relative
;; `:height' twice.  Custom entries that should keep MBType Caps
;; typography should inherit `mbtype-caps-bold-face' (for bold task or
;; priority badges) or `mbtype-caps-face' (for regular badges)
;; instead, which also avoids needing `:inverse-video nil'.

;;; Code:

(require 'cl-lib)
(require 'mbtype)

(defvar hl-line-overlay)
(defvar global-hl-line-overlay)
(defvar org-cycle-level-faces)
(defvar org-level-faces)
(defvar org-n-level-faces)
(declare-function jit-lock-fontify-now "jit-lock" (start end))

(defgroup mbtype-org-modern nil
  "Integration between MBType and `org-modern'."
  :group 'mbtype
  :prefix "mbtype-org-modern-")

(defcustom mbtype-org-modern-face-alist
  '((org-modern-tag . caps)
    (org-modern-todo . caps)
    (org-modern-done . caps)
    (org-modern-priority . caps)
    (org-modern-date-active . monospace)
    (org-modern-date-inactive . monospace)
    (org-modern-time-active . monospace)
    (org-modern-time-inactive . monospace)
    (org-modern-progress-complete . monospace)
    (org-modern-progress-incomplete . monospace)
    (org-modern-block-name . monospace))
  "Alist mapping `org-modern' faces to MBType categories.
Leaves `org-modern-symbol' untouched so heading stars, list
bullets, and checkbox symbols keep their glyph fonts."
  :type mbtype--face-alist-type
  :group 'mbtype-org-modern)

(defvar mbtype-org-modern--align-keywords
  '((mbtype-org-modern--align-heading-badges))
  "Font-lock keyword centering `org-modern' badges on Org headings.")

(defvar mbtype-org-modern--badge-faces
  '(org-modern-label
    org-modern-tag
    org-modern-todo
    org-modern-done
    org-modern-priority
    org-modern-internal-target
    org-modern-radio-target
    org-modern-date-active
    org-modern-date-inactive
    org-modern-time-active
    org-modern-time-inactive)
  "Faces treated as `org-modern' badges for `hl-line' preservation.")

(defvar-local mbtype-org-modern--keywords-installed nil
  "Non-nil while heading badge alignment keywords are installed.")

(defvar-local mbtype-org-modern--hl-overlays nil
  "Alist of (WINDOW SIGNATURE . OVERLAYS) for `hl-line' badges.")

(defvar mbtype-org-modern-mode)

(defun mbtype-org-modern--heading-badge-face-p (face)
  "Return non-nil if FACE is an `org-modern' heading badge."
  (or (memq face
            '(org-modern-todo
              org-modern-done
              org-modern-priority
              org-modern-tag))
      (and (proper-list-p face)
           (consp face)
           (not (keywordp (car face)))
           (or (memq 'org-modern-label (cdr face))
               (memq 'org-modern-tag (cdr face))))))

(defun mbtype-org-modern--heading-raise (heading-face frame)
  "Return a `(raise FACTOR)' value for badges on HEADING-FACE.
Compute the factor from realized font metrics on FRAME, or return
nil when no vertical adjustment is needed."
  (when-let* ((hfont (and (facep heading-face)
                          (face-font heading-face frame ?A)))
              (bfont (and (facep 'org-modern-tag)
                          (face-font 'org-modern-tag frame ?A)))
              (hinfo (font-info hfont frame))
              (binfo (font-info bfont frame)))
    (let ((h-asc (aref hinfo 8))
          (h-desc (aref hinfo 9))
          (b-ht (aref binfo 3))
          (b-asc (aref binfo 8)))
      (when (> b-ht 0)
        (let* ((raise-px (- (/ (- h-asc h-desc) 2.0)
                            (* 0.36 b-asc)))
               (factor (/ raise-px (float b-ht))))
          (when (> factor 0.02)
            (min factor 0.5)))))))

(defun mbtype-org-modern--raise-region (beg end raise)
  "Apply `(raise RAISE)' to `display' properties in BEG..END.
For string replacement `display' values (such as `org-modern' badge
padding strings), attach `(raise RAISE)' as a text property on a copy
of the string while preserving existing properties like `cursor'.
Mark modified spans with `mbtype-org-modern-raised' so agenda
finalization can strip leaked `display' properties."
  (let ((pos beg)
        (spec (list 'raise raise)))
    (while (< pos end)
      (let* ((next (next-single-property-change
                    pos 'display nil end))
             (disp (get-text-property pos 'display)))
        (cond
         ((null disp)
          (add-text-properties
           pos next (list 'display spec
                          'mbtype-org-modern-raised t)))
         ((and (stringp disp) (> (length disp) 0))
          (let ((copy (copy-sequence disp)))
            (add-text-properties
             0 (length copy) (list 'display spec) copy)
            (add-text-properties
             pos next (list 'display copy
                            'mbtype-org-modern-raised t)))))
        (setq pos next)))))

(defun mbtype-org-modern--raised-display-p (disp)
  "Return non-nil if DISP is a `display' value raised by MBType."
  (or (and (consp disp) (eq (car disp) 'raise))
      (and (stringp disp)
           (> (length disp) 0)
           (eq (car-safe (get-text-property 0 'display disp))
               'raise))))

(defun mbtype-org-modern--strip-raised-display ()
  "Strip MBType badge `display' properties in accessible text."
  (let ((pos (point-min))
        (limit (point-max)))
    (with-silent-modifications
      (while (< pos limit)
        (let ((next (next-single-property-change
                     pos 'mbtype-org-modern-raised nil limit)))
          (when (get-text-property pos 'mbtype-org-modern-raised)
            (let ((sub pos))
              (while (< sub next)
                (let* ((sub-next (next-single-property-change
                                  sub 'display nil next))
                       (disp (get-text-property sub 'display)))
                  (when (mbtype-org-modern--raised-display-p disp)
                    (remove-text-properties
                     sub sub-next '(display nil)))
                  (setq sub sub-next))))
            (remove-text-properties
             pos next '(mbtype-org-modern-raised nil)))
          (setq pos next))))))

(defun mbtype-org-modern--clean-agenda-display ()
  "Strip heading badge `display' properties leaked into Org Agenda."
  (when mbtype-org-modern-mode
    (mbtype-org-modern--strip-raised-display)))

(defun mbtype-org-modern--heading-face (stars)
  "Return the Org heading face symbol for a line with STARS stars."
  (let* ((level (if (bound-and-true-p org-odd-levels-only)
                    (1+ (/ (1- stars) 2))
                  stars))
         (count (if (and (boundp 'org-n-level-faces)
                         (integerp org-n-level-faces)
                         (> org-n-level-faces 0))
                    org-n-level-faces
                  8))
         (index (if (and (boundp 'org-cycle-level-faces)
                         (not org-cycle-level-faces))
                    (min level count)
                  (1+ (mod (1- level) count)))))
    (or (and (boundp 'org-level-faces)
             (nth (1- index) org-level-faces))
        (intern-soft (format "org-level-%d" index)))))

(defun mbtype-org-modern--align-heading-badges (limit)
  "Vertically center `org-modern' heading badges up to LIMIT."
  (let ((frame (selected-frame)))
    (when (display-graphic-p frame)
      (while (re-search-forward "^\\(\\*+\\) " limit t)
        (let* ((stars (- (match-end 1) (match-beginning 1)))
               (hface (mbtype-org-modern--heading-face stars))
               (raise (and hface
                           (mbtype-org-modern--heading-raise
                            hface frame)))
               (pos (point))
               (eol (min (line-end-position) limit)))
          (when raise
            (while (< pos eol)
              (let* ((next (next-single-property-change
                            pos 'face nil eol))
                     (face (get-text-property pos 'face)))
                (when (mbtype-org-modern--heading-badge-face-p face)
                  (mbtype-org-modern--raise-region pos next raise))
                (setq pos next))))))))
  nil)

(defun mbtype-org-modern--flush-font-lock ()
  "Flush font-lock across the full buffer when `font-lock-mode' runs."
  (when (bound-and-true-p font-lock-mode)
    (without-restriction
      (font-lock-flush))))

(defun mbtype-org-modern--install-keywords ()
  "Install heading badge alignment keywords in current buffer."
  (when mbtype-org-modern--keywords-installed
    (font-lock-remove-keywords
     nil mbtype-org-modern--align-keywords))
  (font-lock-add-keywords
   nil mbtype-org-modern--align-keywords 'append)
  (unless (memq 'mbtype-org-modern-raised
                font-lock-extra-managed-props)
    (setq-local font-lock-extra-managed-props
                (cons 'mbtype-org-modern-raised
                      font-lock-extra-managed-props)))
  (setq mbtype-org-modern--keywords-installed t)
  (mbtype-org-modern--flush-font-lock))

(defun mbtype-org-modern--remove-keywords ()
  "Remove heading badge alignment keywords from current buffer."
  (when mbtype-org-modern--keywords-installed
    (font-lock-remove-keywords
     nil mbtype-org-modern--align-keywords)
    (without-restriction
      (mbtype-org-modern--strip-raised-display))
    (when (local-variable-p 'font-lock-extra-managed-props)
      (setq-local font-lock-extra-managed-props
                  (remq 'mbtype-org-modern-raised
                        font-lock-extra-managed-props)))
    (setq mbtype-org-modern--keywords-installed nil)
    (mbtype-org-modern--flush-font-lock)))

(defun mbtype-org-modern--clear-hl-entry (window)
  "Delete `hl-line' badge overlays stored for WINDOW in buffer."
  (when-let* ((entry (assq window mbtype-org-modern--hl-overlays)))
    (mapc #'delete-overlay (cddr entry))
    (setq mbtype-org-modern--hl-overlays
          (assq-delete-all window mbtype-org-modern--hl-overlays))))

(defun mbtype-org-modern--clear-hl-overlays ()
  "Delete all `hl-line' badge overlays in the current buffer."
  (dolist (entry mbtype-org-modern--hl-overlays)
    (mapc #'delete-overlay (cddr entry)))
  (setq mbtype-org-modern--hl-overlays nil))

(defun mbtype-org-modern--prune-hl-overlays ()
  "Remove `hl-line' badge overlays for dead or switched windows."
  (let ((buf (current-buffer))
        kept)
    (dolist (entry mbtype-org-modern--hl-overlays)
      (let ((win (car entry)))
        (if (and (window-live-p win) (eq (window-buffer win) buf))
            (push entry kept)
          (mapc #'delete-overlay (cddr entry)))))
    (setq mbtype-org-modern--hl-overlays (nreverse kept))))

(defun mbtype-org-modern--hl-badge-face-p (face)
  "Return non-nil if FACE references an `org-modern' badge face."
  (and face
       (cl-some (lambda (sym)
                  (memq sym mbtype-org-modern--badge-faces))
                (mbtype--flatten-faces face))))

(defun mbtype-org-modern--face-attr (spec attr frame)
  "Resolve face attribute ATTR from face SPEC on FRAME.
Respects explicit nil values (such as `:inverse-video nil') in
property lists, nested face lists, and legacy dotted color specs."
  (let ((items (if (and (proper-list-p spec)
                        (consp spec)
                        (not (keywordp (car spec))))
                   (copy-sequence spec)
                 (list spec)))
        (found 'unspecified)
        visited)
    (while (and items (eq found 'unspecified))
      (let ((item (pop items)))
        (cond
         ((mbtype--plist-p item)
          (let ((cell (plist-member item attr)))
            (if (and cell (not (eq (cadr cell) 'unspecified)))
                (setq found (cadr cell))
              (when-let* ((inh (mbtype--inherit-list
                                (plist-get item :inherit))))
                (setq items (append inh items))))))
         ((and (consp item) (not (proper-list-p item)))
          (when (and (eq attr :background)
                     (eq (car item) 'background-color))
            (setq found (cdr item))))
         ((and (proper-list-p item) (consp item))
          (setq items (append item items)))
         ((and (symbolp item) (not (memq item visited))
               (facep item))
          (push item visited)
          (let ((val (face-attribute item attr frame t)))
            (unless (eq val 'unspecified)
              (setq found val)))))))
    found))

(defun mbtype-org-modern--valid-hl-overlay-p (overlay window)
  "Return non-nil if OVERLAY is active for `hl-line' in WINDOW."
  (and (overlayp overlay)
       (eq (overlay-buffer overlay) (current-buffer))
       (let ((ov-win (overlay-get overlay 'window)))
         (or (null ov-win) (eq ov-win window)))))

(defun mbtype-org-modern--active-hl-overlay (window)
  "Return the active `hl-line' overlay for WINDOW in buffer."
  (cl-find-if
   (lambda (ov)
     (mbtype-org-modern--valid-hl-overlay-p ov window))
   (list (and (bound-and-true-p global-hl-line-mode)
              (window-parameter window 'hl-line-overlay))
         (and (bound-and-true-p hl-line-mode)
              (boundp 'hl-line-overlay)
              hl-line-overlay)
         (and (bound-and-true-p global-hl-line-mode)
              (boundp 'global-hl-line-overlay)
              global-hl-line-overlay))))

(defun mbtype-org-modern--valid-color-p (value)
  "Return non-nil if VALUE is a concrete color string."
  (and (stringp value)
       (not (member value '("unspecified-bg" "unspecified-fg")))))

(defun mbtype-org-modern--next-priority (priority)
  "Return an overlay priority directly above PRIORITY."
  (cond
   ((consp priority)
    (cons (car priority) (1+ (or (cdr priority) 0))))
   ((numberp priority) (1+ priority))
   (t 1)))

(defun mbtype-org-modern--org-modern-buffer-p ()
  "Return non-nil if `org-modern' renders badges in current buffer."
  (or (bound-and-true-p org-modern-mode)
      (memq 'org-modern--pre-redisplay pre-redisplay-functions)))

(defun mbtype-org-modern--make-hl-overlays (beg end frame def-bg
                                                hl-box prio window)
  "Create badge-preserving `hl-line' overlays in BEG..END on FRAME.
Use DEF-BG for `:inverse-video' fallback, HL-BOX for blended borders,
and attach PRIO and WINDOW to each created overlay."
  (let ((pos beg)
        overlays)
    (while (< pos end)
      (let* ((next (next-single-property-change pos 'face nil end))
             (face (get-text-property pos 'face)))
        (when (mbtype-org-modern--hl-badge-face-p face)
          (let* ((inv (mbtype-org-modern--face-attr
                       face :inverse-video frame))
                 (face-bg (mbtype-org-modern--face-attr
                           face :background frame))
                 (bg (if (mbtype-org-modern--valid-color-p face-bg)
                         face-bg
                       (and (eq inv t) def-bg)))
                 (ov-face
                  (append
                   (and (mbtype-org-modern--valid-color-p bg)
                        (list :background bg))
                   (and hl-box (list :box hl-box)))))
            (when ov-face
              (let ((ov (make-overlay pos next nil t)))
                (overlay-put ov 'priority prio)
                (overlay-put ov 'window window)
                (overlay-put ov 'face ov-face)
                (overlay-put ov 'evaporate t)
                (push ov overlays)))))
        (setq pos next)))
    (nreverse overlays)))

(defun mbtype-org-modern--sync-hl-line (window)
  "Preserve `org-modern' badge colors on `hl-line' rows in WINDOW."
  (when (and mbtype-org-modern-mode (window-live-p window))
    (with-current-buffer (window-buffer window)
      (when (or mbtype-org-modern--hl-overlays
                (mbtype-org-modern--org-modern-buffer-p))
        (mbtype-org-modern--prune-hl-overlays)
        (let ((hl-ov (and (mbtype-org-modern--org-modern-buffer-p)
                          (mbtype-org-modern--active-hl-overlay
                           window))))
          (if (not hl-ov)
              (mbtype-org-modern--clear-hl-entry window)
            (let ((frame (window-frame window))
                  (beg (max (overlay-start hl-ov) (point-min)))
                  (end (min (overlay-end hl-ov) (point-max))))
              (when (and (bound-and-true-p font-lock-mode)
                         (bound-and-true-p jit-lock-mode)
                         (< beg end)
                         (text-property-any beg end 'fontified nil))
                (jit-lock-fontify-now beg end))
              (let* ((hl-bg (mbtype-org-modern--face-attr
                             (overlay-get hl-ov 'face)
                             :background frame))
                     (def-bg
                      (face-attribute 'default :background frame t))
                     (lbl-box (and (facep 'org-modern-label)
                                   (face-attribute 'org-modern-label
                                                   :box frame t)))
                     (box-lw (and (listp lbl-box)
                                  (plist-get lbl-box :line-width)))
                     (hl-box
                      (and box-lw
                           (mbtype-org-modern--valid-color-p hl-bg)
                           (list :color hl-bg :line-width box-lw)))
                     (prio (mbtype-org-modern--next-priority
                            (overlay-get hl-ov 'priority)))
                     (sig (list beg end hl-bg def-bg box-lw prio
                                (buffer-modified-tick)))
                     (entry
                      (assq window mbtype-org-modern--hl-overlays)))
                (unless (and entry (equal sig (cadr entry)))
                  (mbtype-org-modern--clear-hl-entry window)
                  (let ((ovs
                         (and (< beg end)
                              (mbtype-org-modern--make-hl-overlays
                               beg end frame def-bg hl-box prio
                               window))))
                    (push (cons window (cons sig ovs))
                          mbtype-org-modern--hl-overlays)))))))))))

(defun mbtype-org-modern--sync-buffer ()
  "Reconcile heading badge alignment in the current buffer."
  (if (and mbtype-org-modern-mode (bound-and-true-p org-modern-mode))
      (mbtype-org-modern--install-keywords)
    (mbtype-org-modern--remove-keywords)
    (mbtype-org-modern--clear-hl-overlays)))

(defun mbtype-org-modern--refresh-buffers ()
  "Refresh heading badges and `hl-line' caches in live buffers."
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when mbtype-org-modern--hl-overlays
        (mbtype-org-modern--clear-hl-overlays))
      (when mbtype-org-modern--keywords-installed
        (mbtype-org-modern--flush-font-lock)))))

(defun mbtype-org-modern--on-mbtype-mode-change ()
  "Refresh `org-modern' buffers when `mbtype-mode' is disabled.
Enable and refresh paths are already handled by
`mbtype-after-refresh-hook'."
  (unless mbtype-mode
    (mbtype-org-modern--refresh-buffers)))

(defun mbtype-org-modern--disable ()
  "Disable `mbtype-org-modern-mode' cleanly across all buffers."
  (remove-hook 'org-agenda-finalize-hook
               #'mbtype-org-modern--clean-agenda-display)
  (remove-hook 'org-modern-mode-hook #'mbtype-org-modern--sync-buffer)
  (remove-hook 'mbtype-after-refresh-hook
               #'mbtype-org-modern--refresh-buffers)
  (remove-hook 'mbtype-mode-hook
               #'mbtype-org-modern--on-mbtype-mode-change)
  (remove-hook 'pre-redisplay-functions
               #'mbtype-org-modern--sync-hl-line)
  (remove-hook 'change-major-mode-hook
               #'mbtype-org-modern--clear-hl-overlays)
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (mbtype-org-modern--remove-keywords)
      (mbtype-org-modern--clear-hl-overlays)))
  (mbtype-unregister-ui-faces 'mbtype-org-modern))

;;;###autoload
(define-minor-mode mbtype-org-modern-mode
  "Map `org-modern' badge and block faces using MBType categories.
Tolerates an absent `org-modern' package and delayed loading, keeps
`org-modern-label' decoration and `org-modern-symbol' intact,
vertically centers Org heading badges, preserves badge colors under
`hl-line', and restores only state owned by this mode."
  :global t
  :group 'mbtype-org-modern
  (if (not mbtype-org-modern-mode)
      (mbtype-org-modern--disable)
    (condition-case error
        (progn
          (mbtype-register-ui-faces 'mbtype-org-modern
                                    'mbtype-org-modern-face-alist)
          (add-hook 'org-agenda-finalize-hook
                    #'mbtype-org-modern--clean-agenda-display -50)
          (add-hook 'org-modern-mode-hook
                    #'mbtype-org-modern--sync-buffer)
          (add-hook 'mbtype-after-refresh-hook
                    #'mbtype-org-modern--refresh-buffers)
          (add-hook 'mbtype-mode-hook
                    #'mbtype-org-modern--on-mbtype-mode-change)
          (add-hook 'pre-redisplay-functions
                    #'mbtype-org-modern--sync-hl-line 90)
          (add-hook 'change-major-mode-hook
                    #'mbtype-org-modern--clear-hl-overlays)
          (dolist (buffer (buffer-list))
            (with-current-buffer buffer
              (when (bound-and-true-p org-modern-mode)
                (mbtype-org-modern--sync-buffer)))))
      ((error quit)
       (setq mbtype-org-modern-mode nil)
       (mbtype-org-modern--disable)
       (signal (car error) (cdr error))))))

(provide 'mbtype-org-modern)
;;; mbtype-org-modern.el ends here

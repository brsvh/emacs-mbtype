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
;; Note that `org-modern-todo-faces' and `org-modern-priority-faces'
;; replace `org-modern-todo' and `org-modern-priority' with
;; `org-modern-label' instead of inheriting them.  Custom entries that
;; should keep MBType Caps typography must explicitly inherit
;; `org-modern-todo' (or `org-modern-done') / `org-modern-priority'
;; (and set `:inverse-video nil' when specifying explicit colors).

;;; Code:

(require 'mbtype)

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

;;;###autoload
(define-minor-mode mbtype-org-modern-mode
  "Map `org-modern' badge and block faces using MBType categories.
Tolerates an absent `org-modern' package and delayed loading, keeps
`org-modern-label' decoration and `org-modern-symbol' intact, and
restores only the faces registered by this mode."
  :global t
  :group 'mbtype-org-modern
  (if mbtype-org-modern-mode
      (condition-case error
          (mbtype-register-ui-faces 'mbtype-org-modern
                                    'mbtype-org-modern-face-alist)
        ((error quit)
         (setq mbtype-org-modern-mode nil)
         (mbtype-unregister-ui-faces 'mbtype-org-modern)
         (signal (car error) (cdr error))))
    (mbtype-unregister-ui-faces 'mbtype-org-modern)))

(provide 'mbtype-org-modern)
;;; mbtype-org-modern.el ends here

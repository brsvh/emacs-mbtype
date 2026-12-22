;;; mbtype-spacious-padding.el --- spacious-padding adapter -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Bingshan Chang

;; Author: Bingshan Chang <chang@bingshan.org>
;; Keywords: faces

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

;; Enable `mbtype-spacious-padding-mode' to keep MBType face
;; ownership synchronized when `spacious-padding' updates or resets
;; mode-line, header-line, and tab-bar padding via
;; `custom-theme-set-faces' outside `enable-theme'.  Safe when
;; `spacious-padding' is absent or loaded later.

;;; Code:

(require 'mbtype)

;;;###autoload
(define-minor-mode mbtype-spacious-padding-mode
  "Coordinate MBType typography with `spacious-padding' face updates.
Tolerates an absent `spacious-padding' package and delayed loading.
Disabling removes only the advice owned by this mode."
  :global t
  :group 'mbtype
  (if mbtype-spacious-padding-mode
      (progn
        (advice-add 'spacious-padding-set-faces :around
                    #'mbtype-call-suspended)
        (advice-add 'spacious-padding-unset-invisible-dividers
                    :around #'mbtype-call-suspended))
    (advice-remove 'spacious-padding-set-faces
                   #'mbtype-call-suspended)
    (advice-remove 'spacious-padding-unset-invisible-dividers
                   #'mbtype-call-suspended)))

(provide 'mbtype-spacious-padding)
;;; mbtype-spacious-padding.el ends here

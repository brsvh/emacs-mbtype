;;; mbtype-modus.el --- Modus themes adapter for MBType -*- lexical-binding: t; -*-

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

;; Enable `mbtype-modus-mode' to keep MBType typography synchronized
;; with the Modus Themes after-load hook without disturbing Modus
;; colors, heading sizes, or decoration.  Safe when `modus-themes'
;; is not installed or loaded later.

;;; Code:

(require 'mbtype)

;;;###autoload
(define-minor-mode mbtype-modus-mode
  "Synchronize MBType typography with Modus Themes after-load hook.
Tolerates an absent `modus-themes' package and delayed loading.
Disabling removes only the hook owned by this mode."
  :global t
  :group 'mbtype
  (if mbtype-modus-mode
      (add-hook 'modus-themes-after-load-theme-hook
                #'mbtype-rebase 90)
    (remove-hook 'modus-themes-after-load-theme-hook
                 #'mbtype-rebase)))

(provide 'mbtype-modus)
;;; mbtype-modus.el ends here

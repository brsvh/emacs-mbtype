;;; mbtype-vertico.el --- Vertico adapter for MBType -*- lexical-binding: t; -*-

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

;; Enable `mbtype-vertico-mode' to map Vertico group titles to MBType
;; Caps while leaving completion candidates and minibuffer input on
;; ordinary letterforms.  Safe when `vertico' is absent or loaded
;; later.

;;; Code:

(require 'mbtype)

(defgroup mbtype-vertico nil
  "Vertico integration for MBType."
  :group 'mbtype
  :prefix "mbtype-vertico-")

(defcustom mbtype-vertico-face-alist
  '((vertico-group-title . caps))
  "Alist mapping Vertico face symbols to MBType categories.
Defaults map `vertico-group-title' to `caps', keeping candidates
and user input on ordinary letterforms."
  :type mbtype--face-alist-type
  :group 'mbtype-vertico)

;;;###autoload
(define-minor-mode mbtype-vertico-mode
  "Map Vertico title faces using MBType categories.
Tolerates an absent `vertico' package and delayed loading.
Disabling restores only the faces registered by this mode."
  :global t
  :group 'mbtype-vertico
  (if mbtype-vertico-mode
      (condition-case error
          (mbtype-register-ui-faces 'mbtype-vertico
                                    'mbtype-vertico-face-alist)
        ((error quit)
         (setq mbtype-vertico-mode nil)
         (mbtype-unregister-ui-faces 'mbtype-vertico)
         (signal (car error) (cdr error))))
    (mbtype-unregister-ui-faces 'mbtype-vertico)))

(provide 'mbtype-vertico)
;;; mbtype-vertico.el ends here

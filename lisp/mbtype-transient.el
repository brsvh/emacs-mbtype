;;; mbtype-transient.el --- Transient adapter for MBType -*- lexical-binding: t; -*-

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

;; Enable `mbtype-transient-mode' to map Transient section headings
;; to MBType Sans while leaving keys, arguments, and suffix labels on
;; ordinary Monospace letterforms.  Safe when `transient' is absent
;; or loaded later.

;;; Code:

(require 'mbtype)

(defgroup mbtype-transient nil
  "Transient integration for MBType."
  :group 'mbtype
  :prefix "mbtype-transient-")

(defcustom mbtype-transient-face-alist
  '((transient-heading . sans))
  "Alist mapping Transient face symbols to MBType categories.
Defaults map `transient-heading' to `sans', keeping keys and suffix
descriptions on ordinary letterforms."
  :type mbtype--face-alist-type
  :group 'mbtype-transient)

;;;###autoload
(define-minor-mode mbtype-transient-mode
  "Map Transient heading faces using MBType categories.
Tolerates an absent `transient' package and delayed loading.
Disabling restores only the faces registered by this mode."
  :global t
  :group 'mbtype-transient
  (if mbtype-transient-mode
      (condition-case error
          (mbtype-register-ui-faces 'mbtype-transient
                                    'mbtype-transient-face-alist)
        ((error quit)
         (setq mbtype-transient-mode nil)
         (mbtype-unregister-ui-faces 'mbtype-transient)
         (signal (car error) (cdr error))))
    (mbtype-unregister-ui-faces 'mbtype-transient)))

(provide 'mbtype-transient)
;;; mbtype-transient.el ends here

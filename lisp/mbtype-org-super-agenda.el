;;; mbtype-org-super-agenda.el --- org-super-agenda adapter for MBType -*- lexical-binding: t; -*-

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

;; Enable `mbtype-org-super-agenda-mode' to map `org-super-agenda'
;; group headings to MBType Caps while leaving agenda items on
;; ordinary Monospace letterforms.  Safe when `org-super-agenda' is
;; absent or loaded later.

;;; Code:

(require 'mbtype)

(defgroup mbtype-org-super-agenda nil
  "Integration between MBType and `org-super-agenda'."
  :group 'mbtype
  :prefix "mbtype-org-super-agenda-")

(defcustom mbtype-org-super-agenda-face-alist
  '((org-super-agenda-header . caps))
  "Alist mapping `org-super-agenda' faces to MBType categories.
Defaults map `org-super-agenda-header' to `caps', keeping group
headings visually distinct from top-level agenda titles and
tabular rows."
  :type mbtype--face-alist-type
  :group 'mbtype-org-super-agenda)

;;;###autoload
(define-minor-mode mbtype-org-super-agenda-mode
  "Map `org-super-agenda' group headings using MBType categories.
Tolerates an absent `org-super-agenda' package and delayed
loading.  Disabling restores only the faces registered by this
mode."
  :global t
  :group 'mbtype-org-super-agenda
  (if mbtype-org-super-agenda-mode
      (condition-case error
          (mbtype-register-ui-faces
           'mbtype-org-super-agenda
           'mbtype-org-super-agenda-face-alist)
        ((error quit)
         (setq mbtype-org-super-agenda-mode nil)
         (mbtype-unregister-ui-faces 'mbtype-org-super-agenda)
         (signal (car error) (cdr error))))
    (mbtype-unregister-ui-faces 'mbtype-org-super-agenda)))

(provide 'mbtype-org-super-agenda)
;;; mbtype-org-super-agenda.el ends here

;;; mbtype-org-agenda.el --- Org Agenda adapter for MBType -*- lexical-binding: t; -*-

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

;; Enable `mbtype-org-agenda-mode' to map Org Agenda structural and
;; date headings to MBType Sans while leaving tabular entry lines,
;; timestamps, and time-grid markers on ordinary Monospace
;; letterforms.  Safe when `org-agenda' is absent or loaded later.

;;; Code:

(require 'mbtype)

(defgroup mbtype-org-agenda nil
  "Integration between MBType and `org-agenda'."
  :group 'mbtype
  :prefix "mbtype-org-agenda-")

(defcustom mbtype-org-agenda-face-alist
  '((org-agenda-structure . sans)
    (org-agenda-structure-secondary . sans)
    (org-agenda-structure-filter . sans)
    (org-agenda-date . sans)
    (org-agenda-date-today . sans)
    (org-agenda-date-weekend . sans)
    (org-agenda-date-weekend-today . sans))
  "Alist mapping Org Agenda heading faces to MBType categories.
Defaults map block and date headers to `sans', leaving tabular
entry rows and time-grid faces on ordinary Monospace letterforms."
  :type mbtype--face-alist-type
  :group 'mbtype-org-agenda)

;;;###autoload
(define-minor-mode mbtype-org-agenda-mode
  "Map Org Agenda heading faces using MBType categories.
Tolerates an absent `org-agenda' package and delayed loading,
keeps tabular agenda entries on Monospace, and restores only the
faces registered by this mode."
  :global t
  :group 'mbtype-org-agenda
  (if mbtype-org-agenda-mode
      (condition-case error
          (mbtype-register-ui-faces 'mbtype-org-agenda
                                    'mbtype-org-agenda-face-alist)
        ((error quit)
         (setq mbtype-org-agenda-mode nil)
         (mbtype-unregister-ui-faces 'mbtype-org-agenda)
         (signal (car error) (cdr error))))
    (mbtype-unregister-ui-faces 'mbtype-org-agenda)))

(provide 'mbtype-org-agenda)
;;; mbtype-org-agenda.el ends here

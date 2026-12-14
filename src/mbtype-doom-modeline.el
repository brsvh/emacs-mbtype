;;; mbtype-doom-modeline.el --- doom-modeline adapter for MBType -*- lexical-binding: t; -*-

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

;; Enable `mbtype-doom-modeline-mode' to refresh doom-modeline's
;; cached mode-line font height and bar graphics whenever MBType
;; updates or restores typography, preserving icon fonts and layout.
;; Safe when `doom-modeline' is absent or loaded later.

;;; Code:

(require 'mbtype)

(declare-function doom-modeline--reset-font-height-cache
                  "doom-modeline-core" (&rest _))
(declare-function doom-modeline-refresh-bars
                  "doom-modeline-segments" ())

(defun mbtype-doom-modeline--sync ()
  "Refresh `doom-modeline' height cache and bars after MBType change."
  (when (bound-and-true-p doom-modeline-mode)
    ;; `doom-modeline--font-height' keys its cache on `:height' alone,
    ;; so changing `:family' via MBType needs an explicit cache reset.
    (when (fboundp 'doom-modeline--reset-font-height-cache)
      (doom-modeline--reset-font-height-cache))
    (when (fboundp 'doom-modeline-refresh-bars)
      (doom-modeline-refresh-bars))
    (force-mode-line-update t)))

(defun mbtype-doom-modeline--on-mode-change ()
  "Sync `doom-modeline' when `mbtype-mode' is disabled.
Refresh and enable paths are already handled by
`mbtype-after-refresh-hook'."
  (unless mbtype-mode
    (mbtype-doom-modeline--sync)))

(defun mbtype-doom-modeline--on-new-frame (frame)
  "Sync `doom-modeline' after MBType sets up a new graphical FRAME."
  (when (and mbtype-mode (not mbtype--suspended)
             (mbtype--frame-eligible-p frame))
    (with-selected-frame frame
      (mbtype-doom-modeline--sync))))

;;;###autoload
(define-minor-mode mbtype-doom-modeline-mode
  "Keep `doom-modeline' metrics synchronized with MBType changes.
Tolerates an absent `doom-modeline' package and delayed loading.
Disabling removes only the hooks owned by this mode."
  :global t
  :group 'mbtype
  (if mbtype-doom-modeline-mode
      (progn
        (add-hook 'mbtype-after-refresh-hook
                  #'mbtype-doom-modeline--sync)
        (add-hook 'mbtype-mode-hook
                  #'mbtype-doom-modeline--on-mode-change)
        (add-hook 'after-make-frame-functions
                  #'mbtype-doom-modeline--on-new-frame 95)
        (when mbtype-mode
          (mbtype-doom-modeline--sync)))
    (remove-hook 'mbtype-after-refresh-hook
                 #'mbtype-doom-modeline--sync)
    (remove-hook 'mbtype-mode-hook
                 #'mbtype-doom-modeline--on-mode-change)
    (remove-hook 'after-make-frame-functions
                 #'mbtype-doom-modeline--on-new-frame)))

(provide 'mbtype-doom-modeline)
;;; mbtype-doom-modeline.el ends here

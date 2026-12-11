;;; mbtype-tests.el --- MBType behavior tests -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Bingshan Chang
;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; Run with nix run . -- -Q --batch -l test/mbtype-tests.el
;; -f ert-run-tests-batch-and-exit.  For graphical tests, use -Q
;; without --batch and set MBTYPE_TEST_DISPLAY to the display name.
;; Batch sessions cover terminal behavior and skip graphical tests.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'face-remap)

(defun mbtype-test--attributes (frame)
  "Return the managed faces' attributes on FRAME."
  (mapcar (lambda (face)
            (cons face
                  (cons (cons :fontset
                              (face-attribute face :fontset frame))
                        (face-all-attributes face frame))))
          '(default fixed-pitch)))

(defvar mbtype-test--before-load
  (mbtype-test--attributes (selected-frame)))

(require 'mbtype)
(require 'mbtype-org)

(defvar mbtype-test--load-effects
  (list (equal mbtype-test--before-load
               (mbtype-test--attributes (selected-frame)))
        mbtype-mode
        (memq #'mbtype--after-load after-load-functions)
        (memq #'mbtype--new-frame after-make-frame-functions)
        (memq #'mbtype--delete-frame delete-frame-functions)
        (advice-member-p #'mbtype--around-theme 'enable-theme)
        (advice-member-p #'mbtype--around-theme 'disable-theme)
        (memq #'mbtype-org--refresh-buffers
              mbtype-after-refresh-hook))
  "Face preservation and lifecycle state immediately after loading.")

(defun mbtype-test--make-frame (&optional font)
  "Create a temporary graphical frame using FONT."
  (let ((noninteractive nil))
    (make-frame-on-display
     (getenv "MBTYPE_TEST_DISPLAY")
     `((window-system . ,(if (featurep 'pgtk) 'pgtk 'x))
       (visibility . nil)
       (mbtype-test . t)
       (font . ,(or font "DejaVu Sans-12"))))))

(defmacro mbtype-test--with-frame (&rest body)
  "Run BODY with isolated typography settings and a temporary frame."
  (declare (indent 0) (debug t))
  `(progn
     (skip-unless (and (display-graphic-p)
                       (getenv "MBTYPE_TEST_DISPLAY")))
     (let* ((mbtype-mode nil)
            (mbtype--frames (make-hash-table :test #'eq))
            (mbtype--rescale-entries nil)
            (mbtype--rescale-specs nil)
            (mbtype--remapping-installed nil)
            (mbtype-monospace-font "DejaVu Sans Mono")
            (mbtype-chinese-monospace-font "TsangerXuanSan02 W03")
            (mbtype-chinese-monospace-fallbacks
             '("LXGW Neo ZhiSong" "LXGW WenKai Mono"))
            (mbtype-japanese-monospace-font nil)
            (mbtype-japanese-monospace-fallbacks nil)
            (mbtype-korean-monospace-font nil)
            (mbtype-korean-monospace-fallbacks nil)
            (mbtype-sans-font nil)
            (mbtype-chinese-sans-font nil)
            (mbtype-chinese-sans-fallbacks nil)
            (mbtype-japanese-sans-font nil)
            (mbtype-japanese-sans-fallbacks nil)
            (mbtype-korean-sans-font nil)
            (mbtype-korean-sans-fallbacks nil)
            (mbtype-serif-font nil)
            (mbtype-chinese-serif-font nil)
            (mbtype-chinese-serif-fallbacks nil)
            (mbtype-japanese-serif-font nil)
            (mbtype-japanese-serif-fallbacks nil)
            (mbtype-korean-serif-font nil)
            (mbtype-korean-serif-fallbacks nil)
            (mbtype-caps-font nil)
            (mbtype-chinese-caps-font nil)
            (mbtype-chinese-caps-fallbacks nil)
            (mbtype-japanese-caps-font nil)
            (mbtype-japanese-caps-fallbacks nil)
            (mbtype-korean-caps-font nil)
            (mbtype-korean-caps-fallbacks nil)
            (mbtype-symbols-font nil)
            (mbtype-symbols-fallbacks nil)
            (mbtype-emoji-font nil)
            (mbtype-emoji-fallbacks nil)
            (mbtype-character-overrides nil)
            (mbtype-han-font-priority '(chinese japanese korean))
            (mbtype-ui-face-alist nil)
            (mbtype-prose-height nil)
            (mbtype-frame-predicate
             (lambda (frame) (frame-parameter frame 'mbtype-test)))
            (saved-rescales (copy-sequence face-font-rescale-alist))
            (saved-remaps
             (copy-tree (default-value 'face-remapping-alist)))
            (frame (mbtype-test--make-frame)))
       (unwind-protect
           (with-selected-frame frame
             ,@body)
         (unwind-protect
             (mbtype-mode -1)
           (setq face-font-rescale-alist saved-rescales)
           (setq-default face-remapping-alist saved-remaps)
           (clear-face-cache)
           (dolist (candidate (frame-list))
             (when (frame-parameter candidate 'mbtype-test)
               (delete-frame candidate t))))))))

(defun mbtype-test--font-at (text &optional face)
  "Return the realized font for TEXT's first character under FACE."
  (with-temp-buffer
    (set-window-buffer (selected-window) (current-buffer))
    (insert (if face (propertize text 'face face) text))
    (goto-char (point-min))
    (redisplay t)
    (font-at (point) (selected-window))))

(defun mbtype-test--family-at (text &optional face)
  "Return the actual font family displaying TEXT's first character."
  (font-get (mbtype-test--font-at text face) :family))

(defun mbtype-test--first-font (frame families)
  "Return the first family name from FAMILIES installed on FRAME."
  (cl-find-if (lambda (family)
                (list-fonts (font-spec :family family) frame 1))
              families))

(defun mbtype-test--composition-glyph (pos)
  "Return (FAMILY . GLYPH-CODE) for the composition at POS, or nil."
  (when-let* ((composition (find-composition pos nil nil t))
              (gstring (copy-tree (nth 2 composition) t))
              (header (aref gstring 0))
              (glyph (aref gstring 2)))
    (cons (font-get (aref header 0) :family) (aref glyph 3))))

(ert-deftest mbtype-load-is-passive ()
  (should (equal mbtype-test--load-effects
                 '(t nil nil nil nil nil nil nil))))

(ert-deftest mbtype-disabled-refresh-is-passive ()
  (let ((before (mbtype-test--attributes (selected-frame))))
    (mbtype-refresh)
    (should-not mbtype-mode)
    (should (equal before
                   (mbtype-test--attributes (selected-frame))))))

(ert-deftest mbtype-terminal-enable-is-safe ()
  (skip-unless (not (display-graphic-p)))
  (let ((before (mbtype-test--attributes (selected-frame))))
    (unwind-protect
        (progn
          (mbtype-mode 1)
          (mbtype-refresh)
          (should (equal before
                         (mbtype-test--attributes (selected-frame)))))
      (mbtype-mode -1))))

(ert-deftest mbtype-default-options-are-valid ()
  (should-not (mbtype--validate-options)))

(ert-deftest mbtype-invalid-configuration-does-not-activate ()
  (let ((mbtype-monospace-font 17))
    (should-error (mbtype-mode 1) :type 'user-error)
    (should-not mbtype-mode)
    (should-not (advice-member-p #'mbtype--around-theme
                                 'enable-theme)))
  (dolist (priority (list '(han) '(chinese chinese) 'chinese))
    (let ((mbtype-han-font-priority priority))
      (should-error (mbtype-mode 1) :type 'user-error)
      (should-not mbtype-mode)))
  (dolist (spec (list '(:unknown "DejaVu Sans")
                      '(:family "DejaVu Sans" :scale 0)
                      '(:family "DejaVu Sans" :weight "bold")
                      '(:weight bold)))
    (let ((mbtype-serif-font spec))
      (should-error (mbtype-mode 1) :type 'user-error)
      (should-not mbtype-mode)))
  (let ((mbtype-character-overrides '(("a" . "DejaVu Sans"))))
    (should-error (mbtype-mode 1) :type 'user-error)
    (should-not mbtype-mode))
  (let ((mbtype-japanese-monospace-font ""))
    (should-error (mbtype-mode 1) :type 'user-error)
    (should-not mbtype-mode))
  (let ((mbtype-korean-monospace-fallbacks '(12)))
    (should-error (mbtype-mode 1) :type 'user-error)
    (should-not mbtype-mode))
  (let ((mbtype-ui-face-alist '((mode-line . unknown))))
    (should-error (mbtype-mode 1) :type 'user-error)
    (should-not mbtype-mode))
  (dolist (height (list 0 -1 "tall"))
    (let ((mbtype-prose-height height))
      (should-error (mbtype-mode 1) :type 'user-error)
      (should-not mbtype-mode)
      (with-temp-buffer
        (should-error (mbtype-prose-mode 1) :type 'user-error)
        (should-not mbtype-prose-mode))))
  (let ((mbtype-org-face-alist '((org-table . bogus))))
    (with-temp-buffer
      (should-error (mbtype-org-mode 1) :type 'user-error)
      (should-not mbtype-org-mode)
      (should-not (bound-and-true-p mbtype-prose-mode))
      (should-not (memq #'mbtype-org--refresh-buffers
                        mbtype-after-refresh-hook)))))

(ert-deftest mbtype-applies-and-restores-fonts ()
  (mbtype-test--with-frame
    (let ((before (mbtype-test--attributes frame)))
      (mbtype-mode 1)
      (should (equal (face-attribute 'default :family frame)
                     "DejaVu Sans Mono"))
      (should (eq (mbtype-test--family-at "Latin")
                  'DejaVu\ Sans\ Mono))
      (mbtype-mode -1)
      (should (equal before (mbtype-test--attributes frame))))))

(ert-deftest mbtype-preserves-other-face-attributes ()
  (mbtype-test--with-frame
    (set-face-attribute 'fixed-pitch frame
                        :height 1.2
                        :weight 'bold
                        :foreground "red")
    (let ((height (face-attribute 'default :height frame)))
      (mbtype-mode 1)
      (should (= height (face-attribute 'default :height frame)))
      (dolist (pair '((:height . 1.2) (:weight . bold)
                      (:foreground . "red")))
        (should (equal (cdr pair)
                       (face-attribute 'fixed-pitch (car pair)
                                       frame)))))))

(ert-deftest mbtype-chinese-primary-and-fallback ()
  (mbtype-test--with-frame
    (mbtype-mode 1)
    (should (eq (mbtype-test--family-at "中文")
                'TsangerXuanSan02))
    (setq mbtype-chinese-monospace-font "MBType Missing Chinese"
          mbtype-chinese-monospace-fallbacks '("LXGW WenKai Mono"))
    (mbtype-refresh)
    (should (eq (mbtype-test--family-at "中文")
                'LXGW\ WenKai\ Mono))))

(ert-deftest mbtype-missing-fonts-preserve-the-existing-setup ()
  (mbtype-test--with-frame
    (setq mbtype-monospace-font "MBType Missing Latin"
          mbtype-chinese-monospace-font "MBType Missing Chinese"
          mbtype-chinese-monospace-fallbacks nil)
    (let ((before (mbtype-test--attributes frame)))
      (mbtype-mode 1)
      (should (equal before (mbtype-test--attributes frame)))
      (mbtype-mode -1)
      (should (equal before (mbtype-test--attributes frame))))))

(ert-deftest mbtype-refresh-does-not-accumulate-state ()
  (mbtype-test--with-frame
    (mbtype-mode 1)
    (let ((before (mbtype-test--attributes frame))
          (fontsets (fontset-list)))
      (dotimes (_ 3)
        (mbtype-mode 1)
        (mbtype-refresh))
      (should (equal before (mbtype-test--attributes frame)))
      (should (equal fontsets (fontset-list)))
      (mbtype-mode -1)
      (should-not (memq #'mbtype--new-frame
                        after-make-frame-functions))
      (should-not (advice-member-p #'mbtype--around-theme
                                   'disable-theme)))))

(ert-deftest mbtype-retains-a-later-family-change ()
  (mbtype-test--with-frame
    (mbtype-mode 1)
    (set-face-attribute 'fixed-pitch frame :family "DejaVu Serif")
    (mbtype-refresh)
    (should (equal (face-attribute 'fixed-pitch :family frame)
                   "DejaVu Serif"))
    (mbtype-mode -1)
    (should (equal (face-attribute 'fixed-pitch :family frame)
                   "DejaVu Serif"))))

(ert-deftest mbtype-retains-custom-fontsets ()
  (mbtype-test--with-frame
    (let ((name "-*-*-*-*-*-*-*-*-*-*-*-*-fontset-mbtypetest"))
      (new-fontset name nil)
      (set-fontset-font name #x2605
                        (font-spec :family "DejaVu Serif"))
      (set-face-attribute 'fixed-pitch frame :fontset name)
      (let ((mapping (fontset-font name #x2605 t)))
        (mbtype-mode 1)
        (mbtype-refresh)
        (should (equal (face-attribute 'fixed-pitch :fontset frame)
                       name))
        (should (equal mapping (fontset-font name #x2605 t)))
        (mbtype-mode -1)
        (should (equal (face-attribute 'fixed-pitch :fontset frame)
                       name))))))

(ert-deftest mbtype-retains-a-later-fontset-change ()
  (mbtype-test--with-frame
    (mbtype-mode 1)
    (let ((name "-*-*-*-*-*-*-*-*-*-*-*-*-fontset-mbtypelater"))
      (new-fontset name nil)
      (set-face-attribute 'fixed-pitch frame :fontset name)
      (mbtype-refresh)
      (mbtype-mode -1)
      (should (equal (face-attribute 'fixed-pitch :fontset frame)
                     name)))))

(ert-deftest mbtype-category-can-be-disabled ()
  (mbtype-test--with-frame
    (let ((binding (face-attribute 'default :fontset frame)))
      (mbtype-mode 1)
      (should-not (equal binding
                         (face-attribute 'default :fontset frame)))
      (setq mbtype-chinese-monospace-font nil)
      (mbtype-refresh)
      (should (equal binding
                     (face-attribute 'default :fontset frame)))
      (should (equal (face-attribute 'fixed-pitch :family frame)
                     "DejaVu Sans Mono")))))

(deftheme mbtype-test--theme "Theme for MBType acceptance tests.")

(defmacro mbtype-test--with-theme (family &rest body)
  "Run BODY with the test theme's default FAMILY, then disable it."
  (declare (indent 1) (debug t))
  `(unwind-protect
       (progn
         ;; Disabling a theme retains its definition.
         (put 'mbtype-test--theme 'theme-settings nil)
         (custom-theme-set-faces
          'mbtype-test--theme
          (list 'default (list (list t (list :family ,family)))))
         ,@body)
     (disable-theme 'mbtype-test--theme)))

(ert-deftest mbtype-theme-changes-update-the-restoration-baseline ()
  (dolist (family '("DejaVu Serif" "DejaVu Sans Mono"))
    (ert-info ((format "Theme family: %s" family))
      (mbtype-test--with-frame
        (mbtype-test--with-theme family
          (mbtype-mode 1)
          (enable-theme 'mbtype-test--theme)
          (should (equal (face-attribute 'default :family frame)
                         "DejaVu Sans Mono"))
          (mbtype-mode -1)
          (should (equal (face-attribute 'default :family frame)
                         family)))))))

(ert-deftest mbtype-theme-errors-leave-the-mode-consistent ()
  (mbtype-test--with-frame
    (mbtype-test--with-theme "DejaVu Serif"
      (mbtype-mode 1)
      (let ((enable-theme-functions
             (list (lambda (theme)
                     (when (eq theme 'mbtype-test--theme)
                       (error "Theme setup failed"))))))
        (should-error (enable-theme 'mbtype-test--theme)))
      (should mbtype-mode)
      (should (equal (face-attribute 'default :family frame)
                     "DejaVu Sans Mono"))
      (mbtype-mode -1)
      (should (equal (face-attribute 'default :family frame)
                     "DejaVu Serif")))))

(ert-deftest mbtype-can-be-disabled-during-a-theme-change ()
  (mbtype-test--with-frame
    (mbtype-test--with-theme "DejaVu Serif"
      (mbtype-mode 1)
      (let ((enable-theme-functions
             (list (lambda (theme)
                     (when (eq theme 'mbtype-test--theme)
                       (mbtype-mode -1))))))
        (enable-theme 'mbtype-test--theme))
      (should-not mbtype-mode)
      (should (equal (face-attribute 'default :family frame)
                     "DejaVu Serif")))))

(ert-deftest mbtype-failed-enabling-restores-earlier-writes ()
  (dolist (failed-face '(default fixed-pitch))
    (ert-info ((format "Failed face: %s" failed-face))
      (mbtype-test--with-frame
        (let ((before (mbtype-test--attributes frame))
              (setter (symbol-function 'set-face-attribute))
              (fail t))
          (cl-letf (((symbol-function 'set-face-attribute)
                     (lambda (face target &rest attributes)
                       (prog1 (apply setter face target attributes)
                         (when (and fail (eq target frame)
                                    (eq face failed-face))
                           (setq fail nil)
                           (error "Face setup failed"))))))
            (should-error (mbtype-mode 1)))
          (should-not mbtype-mode)
          (should (equal before (mbtype-test--attributes frame)))
          (should-not (advice-member-p #'mbtype--around-theme
                                       'enable-theme)))))))

(ert-deftest mbtype-does-not-change-the-global-fontset ()
  (mbtype-test--with-frame
    (let ((before (fontset-font "fontset-default" ?中 t)))
      (mbtype-mode 1)
      (mbtype-refresh)
      (should (equal before
                     (fontset-font "fontset-default" ?中 t)))
      (mbtype-mode -1)
      (should (equal before
                     (fontset-font "fontset-default" ?中 t))))))

(ert-deftest mbtype-new-frame-does-not-reset-existing-frames ()
  (mbtype-test--with-frame
    (mbtype-mode 1)
    (let* ((before (mbtype-test--attributes frame))
           (other (mbtype-test--make-frame "DejaVu Sans-16")))
      (should (equal before (mbtype-test--attributes frame)))
      (should (equal (face-attribute 'default :family other)
                     "DejaVu Sans Mono"))
      (should-not (= (face-attribute 'default :height frame)
                     (face-attribute 'default :height other))))))

(ert-deftest mbtype-refresh-releases-excluded-frames ()
  (mbtype-test--with-frame
    (let ((before (mbtype-test--attributes frame)))
      (mbtype-mode 1)
      (setq mbtype-frame-predicate #'ignore)
      (mbtype-refresh)
      (should (equal before (mbtype-test--attributes frame))))))

(ert-deftest mbtype-cjk-scripts-and-han-priority ()
  (mbtype-test--with-frame
    (let ((japanese (mbtype-test--first-font
                     frame '("Harano Aji Mincho" "IPAexMincho")))
          (korean (mbtype-test--first-font
                   frame '("UnBatang" "Baekmuk Batang"))))
      (skip-unless (and japanese korean))
      (let ((jp-sym (intern japanese))
            (ko-sym (intern korean)))
        (setq mbtype-japanese-monospace-font japanese
              mbtype-korean-monospace-font korean
              mbtype-han-font-priority '(chinese japanese korean))
        (mbtype-mode 1)
        (should (eq (mbtype-test--family-at "骨") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "、") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "ㄅ") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "あ") jp-sym))
        (should (eq (mbtype-test--family-at "한") ko-sym))
        (setq mbtype-han-font-priority '(japanese chinese korean))
        (mbtype-refresh)
        (should (eq (mbtype-test--family-at "骨") jp-sym))
        (should (eq (mbtype-test--family-at "、") jp-sym))
        (should (eq (mbtype-test--family-at "ㄅ") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "あ") jp-sym))
        (should (eq (mbtype-test--family-at "한") ko-sym))
        (setq mbtype-han-font-priority '(korean chinese))
        (mbtype-refresh)
        (should (eq (mbtype-test--family-at "骨") ko-sym))
        (should (eq (mbtype-test--family-at "あ") jp-sym))
        (setq mbtype-japanese-monospace-font "MBType Missing Japanese"
              mbtype-han-font-priority '(japanese chinese))
        (mbtype-refresh)
        (should (eq (mbtype-test--family-at "骨")
                    'TsangerXuanSan02))))))

(ert-deftest mbtype-han-priority-missing-glyph-fallback ()
  (mbtype-test--with-frame
    (let ((japanese (mbtype-test--first-font
                     frame '("IPAexMincho" "Harano Aji Mincho"))))
      (skip-unless japanese)
      (let ((native-family (mbtype-test--family-at "辻"))
            (jp-sym (intern japanese)))
        (setq mbtype-chinese-monospace-fallbacks nil
              mbtype-japanese-monospace-font japanese
              mbtype-han-font-priority '(chinese japanese))
        (mbtype-mode 1)
        (should (eq (mbtype-test--family-at "中") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "辻") jp-sym))
        (setq mbtype-han-font-priority '(chinese))
        (mbtype-refresh)
        (should (eq (mbtype-test--family-at "中") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "辻") native-family))))))

(ert-deftest mbtype-nil-han-priority-restores-native-shared ()
  (mbtype-test--with-frame
    (let ((japanese (mbtype-test--first-font
                     frame '("Harano Aji Mincho" "IPAexMincho")))
          (korean (mbtype-test--first-font
                   frame '("UnBatang" "Baekmuk Batang"))))
      (skip-unless (and japanese korean))
      (let ((before (mbtype-test--attributes frame))
            (native-han (mbtype-test--family-at "骨"))
            (jp-sym (intern japanese))
            (ko-sym (intern korean)))
        (setq mbtype-japanese-monospace-font japanese
              mbtype-korean-monospace-font korean
              mbtype-han-font-priority '(japanese chinese korean))
        (mbtype-mode 1)
        (should (eq (mbtype-test--family-at "骨") jp-sym))
        (setq mbtype-han-font-priority nil)
        (mbtype-refresh)
        (should (eq (mbtype-test--family-at "骨") native-han))
        (should (eq (mbtype-test--family-at "ㄅ") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "あ") jp-sym))
        (should (eq (mbtype-test--family-at "한") ko-sym))
        (mbtype-mode -1)
        (should (equal before (mbtype-test--attributes frame)))))))

(ert-deftest mbtype-variation-sequences-refresh ()
  (mbtype-test--with-frame
    (skip-unless (and (list-fonts
                       (font-spec :family "Harano Aji Mincho")
                       frame 1)
                      (list-fonts
                       (font-spec :family "IPAexMincho")
                       frame 1)))
    (let ((sample "\u845b\U000e0100 \u845b\U000e0101"))
      (setq mbtype-chinese-monospace-font nil
            mbtype-japanese-monospace-font "Harano Aji Mincho"
            mbtype-han-font-priority '(japanese))
      (mbtype-mode 1)
      (with-temp-buffer
        (set-window-buffer (selected-window) (current-buffer))
        (insert sample)
        (redisplay t)
        (should (equal (buffer-string) sample))
        (let ((h1 (mbtype-test--composition-glyph (point-min)))
              (h2 (mbtype-test--composition-glyph (+ (point-min) 3))))
          (should (eq (car h1) 'Harano\ Aji\ Mincho))
          (should (eq (car h2) 'Harano\ Aji\ Mincho))
          (should-not (= (cdr h1) (cdr h2)))
          (setq mbtype-japanese-monospace-font "IPAexMincho")
          (mbtype-refresh)
          (redisplay t)
          (should (equal (buffer-string) sample))
          (let ((i1 (mbtype-test--composition-glyph (point-min)))
                (i2 (mbtype-test--composition-glyph
                     (+ (point-min) 3))))
            (should (eq (car i1) 'IPAexMincho))
            (should (eq (car i2) 'IPAexMincho))
            (should-not (= (cdr i1) (cdr i2))))
          (setq mbtype-japanese-monospace-font "Harano Aji Mincho")
          (mbtype-refresh)
          (redisplay t)
          (should (equal (mbtype-test--composition-glyph (point-min))
                         h1))
          (should (equal (mbtype-test--composition-glyph
                          (+ (point-min) 3))
                         h2)))))))

(ert-deftest mbtype-four-styles-and-upright-cjk-emphasis ()
  (mbtype-test--with-frame
    (skip-unless (list-fonts
                  (font-spec :family "LXGW WenKai Mono"
                             :weight 'medium
                             :slant 'normal)
                  frame 1))
    (let ((before-remaps (copy-tree
                          (default-value 'face-remapping-alist)))
          (native-it (mbtype-test--family-at "中" 'italic)))
      (setq mbtype-chinese-monospace-font
            '( :family "TsangerXuanSan02 W03"
               :italic ( :family "LXGW WenKai Mono"
                         :slant normal)
               :bold-italic ( :family "LXGW WenKai Mono"
                              :weight medium
                              :slant normal)))
      (mbtype-mode 1)
      (let ((lat-reg (mbtype-test--font-at "A"))
            (lat-bold (mbtype-test--font-at "A" 'bold))
            (lat-it (mbtype-test--font-at "A" 'italic))
            (lat-bi (mbtype-test--font-at "A" 'bold-italic))
            (cjk-reg (mbtype-test--font-at "中"))
            (cjk-it (mbtype-test--font-at "中" 'italic))
            (cjk-bi (mbtype-test--font-at "中" 'bold-italic)))
        (should (eq (font-get lat-reg :family) 'DejaVu\ Sans\ Mono))
        (should (eq (font-get lat-bold :weight) 'bold))
        (should (memq (font-get lat-it :slant) '(italic oblique)))
        (should (eq (font-get lat-bi :weight) 'bold))
        (should (memq (font-get lat-bi :slant) '(italic oblique)))
        (should (eq (font-get cjk-reg :family) 'TsangerXuanSan02))
        (should (eq (font-get cjk-it :family) 'LXGW\ WenKai\ Mono))
        (should (eq (font-get cjk-it :slant) 'normal))
        (should (eq (font-get cjk-bi :family) 'LXGW\ WenKai\ Mono))
        (should (eq (font-get cjk-bi :weight) 'medium))
        (should (eq (font-get cjk-bi :slant) 'normal)))
      (mbtype-mode -1)
      (should (equal before-remaps
                     (default-value 'face-remapping-alist)))
      (should (eq (mbtype-test--family-at "中" 'italic) native-it)))))

(ert-deftest mbtype-categories-and-emphasized-monospace-in-prose ()
  (mbtype-test--with-frame
    (skip-unless (and (list-fonts
                       (font-spec :family "Harano Aji Mincho")
                       frame 1)
                      (list-fonts
                       (font-spec :family "LXGW WenKai"
                                  :weight 'medium
                                  :slant 'normal)
                       frame 1)
                      (list-fonts
                       (font-spec :family "LXGW WenKai Mono"
                                  :slant 'normal)
                       frame 1)))
    (setq mbtype-chinese-monospace-font
          '( :family "TsangerXuanSan02 W03"
             :italic ( :family "LXGW WenKai Mono"
                       :slant normal))
          mbtype-serif-font "DejaVu Serif"
          mbtype-chinese-serif-font
          '( :family "Harano Aji Mincho"
             :italic ( :family "LXGW WenKai"
                       :slant normal)
             :bold-italic ( :family "LXGW WenKai"
                            :weight medium
                            :slant normal))
          mbtype-sans-font "DejaVu Sans"
          mbtype-caps-font '( :family "DejaVu Sans"
                              :slant normal))
    (mbtype-mode 1)
    (should (stringp (mbtype-category-fontset 'serif 'italic frame)))
    (with-temp-buffer
      (set-window-buffer (selected-window) (current-buffer))
      (face-remap-add-relative
       'default (mbtype-category-face 'serif 'regular))
      (face-remap-add-relative
       'italic (mbtype-category-face 'serif 'italic))
      (face-remap-add-relative
       'bold-italic (mbtype-category-face 'serif 'bold-italic))
      (insert "A中"
              (propertize "A中" 'face 'italic)
              (propertize "A中" 'face 'bold-italic)
              (propertize "A中" 'face
                          (mbtype-category-face 'monospace 'italic))
              (propertize "A" 'face
                          (mbtype-category-face 'sans 'bold))
              (propertize "A" 'face
                          (mbtype-category-face 'caps 'italic)))
      (redisplay t)
      (should (eq (font-get (font-at 1 (selected-window)) :family)
                  'DejaVu\ Serif))
      (should (eq (font-get (font-at 2 (selected-window)) :family)
                  'Harano\ Aji\ Mincho))
      (should (eq (font-get (font-at 3 (selected-window)) :slant)
                  'italic))
      (should (eq (font-get (font-at 4 (selected-window)) :family)
                  'LXGW\ WenKai))
      (should (eq (font-get (font-at 4 (selected-window)) :slant)
                  'normal))
      (should (eq (font-get (font-at 6 (selected-window)) :family)
                  'LXGW\ WenKai))
      (should (eq (font-get (font-at 6 (selected-window)) :weight)
                  'medium))
      (should (eq (font-get (font-at 7 (selected-window)) :family)
                  'DejaVu\ Sans\ Mono))
      (should (memq (font-get (font-at 7 (selected-window)) :slant)
                    '(italic oblique)))
      (should (eq (font-get (font-at 8 (selected-window)) :family)
                  'LXGW\ WenKai\ Mono))
      (should (eq (font-get (font-at 8 (selected-window)) :slant)
                  'normal))
      (should (eq (font-get (font-at 9 (selected-window)) :family)
                  'DejaVu\ Sans))
      (should (eq (font-get (font-at 9 (selected-window)) :weight)
                  'bold))
      (should (eq (font-get (font-at 10 (selected-window)) :slant)
                  'normal)))
    (mbtype-mode -1)
    (should-not (mbtype-category-fontset 'serif 'italic frame))))

(ert-deftest mbtype-scaling-preserves-user-rescales ()
  (mbtype-test--with-frame
    (let ((sentinel (cons "MBType-User-Sentinel" 1.5)))
      (push sentinel face-font-rescale-alist)
      (mbtype-mode 1)
      (let ((base-size (font-get (mbtype-test--font-at "中") :size)))
        (setq mbtype-chinese-monospace-font
              '( :family "TsangerXuanSan02 W03"
                 :scale 1.25))
        (mbtype-refresh)
        (should (> (font-get (mbtype-test--font-at "中") :size)
                   base-size))
        (should (memq sentinel face-font-rescale-alist))
        (mbtype-mode -1)
        (should (memq sentinel face-font-rescale-alist))
        (should-not mbtype--rescale-entries)))))

(ert-deftest mbtype-symbols-emoji-overrides-and-protected-icons ()
  (mbtype-test--with-frame
    (let ((emoji (mbtype-test--first-font
                  frame '("Noto Color Emoji" "Twemoji Mozilla")))
          (icon (mbtype-test--first-font
                 frame '("Symbols Nerd Font Mono"
                         "Symbols Nerd Font"))))
      (skip-unless (and emoji icon
                        (list-fonts
                         (font-spec :family "LXGW WenKai") frame 1)))
      (setq mbtype-symbols-font "DejaVu Sans"
            mbtype-emoji-font emoji
            mbtype-character-overrides
            '((#x9aa8 . "LXGW WenKai")))
      (mbtype-mode 1)
      (with-temp-buffer
        (set-window-buffer (selected-window) (current-buffer))
        (insert "中骨👨‍👩‍👧‍👦👍🏽"
                (propertize "\ue0a0" 'face (list :family icon)))
        (redisplay t)
        (should (eq (font-get (font-at 1 (selected-window)) :family)
                    'TsangerXuanSan02))
        (should (eq (font-get (font-at 2 (selected-window)) :family)
                    'LXGW\ WenKai))
        (should (eq (font-get (font-at 3 (selected-window)) :family)
                    (intern emoji)))
        (let ((zwj (find-composition 3 nil nil t))
              (tone (find-composition 10 nil nil t)))
          (should (equal (list (nth 0 zwj) (nth 1 zwj)) '(3 10)))
          (should (equal (list (nth 0 tone) (nth 1 tone)) '(10 12))))
        (should (eq (font-get (font-at 12 (selected-window)) :family)
                    (intern icon)))))))

(ert-deftest mbtype-diagnostics-report-the-actual-font ()
  (mbtype-test--with-frame
    (skip-unless (list-fonts
                  (font-spec :family "LXGW WenKai") frame 1))
    (setq mbtype-character-overrides '((#x9aa8 . "LXGW WenKai")))
    (mbtype-mode 1)
    (unwind-protect
        (with-temp-buffer
          (set-window-buffer (selected-window) (current-buffer))
          (insert "中文骨")
          (goto-char (point-min))
          (mbtype-describe-at-point)
          (with-current-buffer "*MBType*"
            (let ((text (buffer-string)))
              (should (string-match-p
                       "Category: monospace; style: regular"
                       text))
              (should (string-match-p ":family: TsangerXuanSan02"
                                      text))
              (should (string-match-p "U\\+4E2D" text))
              (should (string-match-p "script: han" text))
              (should (string-match-p
                       "Han priority: (chinese japanese korean)"
                       text))
              (should (string-match-p
                       "Available shared Han candidates:"
                       text))
              (should (string-match-p "Japanese choice:" text))
              (should (string-match-p "Korean choice:" text))))
          (goto-char 3)
          (mbtype-describe-at-point)
          (with-current-buffer "*MBType*"
            (let ((text (buffer-string)))
              (should (string-match-p "Matches override primary"
                                      text))
              (should (string-match-p "Character override:" text)))))
      (when (get-buffer "*MBType*")
        (kill-buffer "*MBType*")))))

(ert-deftest mbtype-ui-faces-map-preserve-and-restore ()
  (mbtype-test--with-frame
    (require 'outline)
    (require 'info)
    (require 'tab-bar)
    (require 'tab-line)
    (skip-unless (and (list-fonts (font-spec :family "DejaVu Sans")
                                  frame 1)
                      (list-fonts (font-spec :family "DejaVu Serif")
                                  frame 1)
                      (list-fonts (font-spec :family "LXGW WenKai")
                                  frame 1)))
    (setq mbtype-sans-font "DejaVu Sans"
          mbtype-serif-font "DejaVu Serif"
          mbtype-chinese-serif-font "LXGW WenKai"
          mbtype-caps-font '( :family "DejaVu Sans Mono"
                              :slant normal)
          mbtype-ui-face-alist
          '((variable-pitch . serif)
            (header-line . monospace)
            (tab-line . monospace)
            (tab-bar . monospace)
            (mode-line . caps)
            (mode-line-active . caps)
            (mode-line-inactive . caps)
            (mode-line-buffer-id . caps)
            (minibuffer-prompt . caps)
            (completions-group-title . caps)
            (outline-1 . sans)
            (info-title-1 . sans)
            (info-title-2 . sans)
            (info-title-3 . sans)
            (info-title-4 . sans)))
    (let ((vp-fam (face-attribute 'variable-pitch :family frame nil))
          (vp-inh (face-attribute 'variable-pitch :inherit frame nil))
          (vp-fs (face-attribute 'variable-pitch :fontset frame nil))
          (ml-inh (face-attribute 'mode-line :inherit frame nil))
          (hl-inh (face-attribute 'header-line :inherit frame nil))
          (cg-sl (face-attribute 'completions-group-title
                                 :slant frame nil))
          (cg-fg (face-attribute 'completions-group-title
                                 :foreground frame t))
          (it1-sz (font-get (mbtype-test--font-at "A" 'info-title-1)
                            :size))
          (it4-sz (font-get (mbtype-test--font-at "A" 'info-title-4)
                            :size)))
      (mbtype-mode 1)
      (should (eq (mbtype-test--family-at "A" 'variable-pitch)
                  'DejaVu\ Serif))
      (should (eq (mbtype-test--family-at "中" 'variable-pitch)
                  'LXGW\ WenKai))
      (should (eq (face-attribute 'variable-pitch :fontset frame nil)
                  vp-fs))
      (should (eq (mbtype-test--family-at "A" 'header-line)
                  'DejaVu\ Sans\ Mono))
      (should (eq (mbtype-test--family-at "A" 'tab-line)
                  'DejaVu\ Sans\ Mono))
      (should (eq (mbtype-test--family-at "A" 'tab-bar)
                  'DejaVu\ Sans\ Mono))
      (should (eq (mbtype-test--family-at "A" 'mode-line)
                  'DejaVu\ Sans\ Mono))
      (should (eq (mbtype-test--family-at "A" 'minibuffer-prompt)
                  'DejaVu\ Sans\ Mono))
      (should (eq (font-get (mbtype-test--font-at
                             "A" 'completions-group-title) :slant)
                  'normal))
      (should (equal (face-attribute 'completions-group-title
                                     :foreground frame t)
                     cg-fg))
      (should (eq (mbtype-test--family-at "A" 'outline-1)
                  'DejaVu\ Sans))
      (should (eq (mbtype-test--family-at "A" 'info-title-1)
                  'DejaVu\ Sans))
      (should (> (font-get (mbtype-test--font-at "A" 'info-title-1)
                           :size)
                 (font-get (mbtype-test--font-at "A" 'info-title-4)
                           :size)))
      (should (= (font-get (mbtype-test--font-at "A" 'info-title-1)
                           :size)
                 it1-sz))
      (should (= (font-get (mbtype-test--font-at "A" 'info-title-4)
                           :size)
                 it4-sz))
      (set-face-attribute 'variable-pitch frame :family "DejaVu Sans")
      (mbtype-refresh)
      (should (equal (face-attribute 'variable-pitch :family frame)
                     "DejaVu Sans"))
      (mbtype-mode -1)
      (should-not (memq #'mbtype--after-load after-load-functions))
      (should (equal (face-attribute 'variable-pitch :family frame)
                     "DejaVu Sans"))
      (should (equal (face-attribute 'variable-pitch :inherit
                                     frame nil)
                     vp-inh))
      (should (equal (face-attribute 'mode-line :inherit frame nil)
                     ml-inh))
      (should (equal (face-attribute 'header-line :inherit frame nil)
                     hl-inh))
      (should (equal (face-attribute 'completions-group-title
                                     :slant frame nil)
                     cg-sl))
      (set-face-attribute 'variable-pitch frame :family vp-fam))))

(ert-deftest mbtype-ui-faces-delayed-load ()
  (mbtype-test--with-frame
    (skip-unless (list-fonts (font-spec :family "DejaVu Sans")
                             frame 1))
    (let* ((face (intern (format "mbtype-test-late-face-%d"
                                 (random 1000000))))
           (file (make-temp-file "mbtype-late-" nil ".el")))
      (unwind-protect
          (progn
            (with-temp-file file
              (insert (format "(defface %s '((t :weight bold)) %S)\n"
                              face "t")))
            (setq mbtype-sans-font "DejaVu Sans"
                  mbtype-ui-face-alist (list (cons face 'sans)))
            (mbtype-mode 1)
            (should-not (facep face))
            (load file nil t)
            (should (facep face))
            (should (eq (mbtype-test--family-at "A" face)
                        'DejaVu\ Sans))
            (mbtype-mode -1)
            (should (eq (face-attribute face :inherit frame nil)
                        'unspecified)))
        (when (file-exists-p file)
          (delete-file file))))))

(ert-deftest mbtype-prose-mode-coexists-and-scales-inline-code ()
  (mbtype-test--with-frame
    (require 'outline)
    (skip-unless (and (list-fonts (font-spec :family "DejaVu Sans")
                                  frame 1)
                      (list-fonts (font-spec :family "DejaVu Serif")
                                  frame 1)
                      (list-fonts (font-spec :family "LXGW WenKai")
                                  frame 1)
                      (list-fonts (font-spec
                                   :family "Harano Aji Mincho")
                                  frame 1)))
    (setq mbtype-sans-font "DejaVu Sans"
          mbtype-serif-font "DejaVu Serif"
          mbtype-chinese-serif-font
          '( :family "Harano Aji Mincho"
             :italic ( :family "LXGW WenKai"
                       :slant normal)
             :bold-italic ( :family "LXGW WenKai"
                            :weight medium
                            :slant normal))
          mbtype-ui-face-alist '((variable-pitch . serif)
                                 (outline-1 . sans))
          mbtype-prose-height 1.25)
    (let ((code-buf (generate-new-buffer " *mbtype-code*"))
          (prose-buf (generate-new-buffer " *mbtype-prose*")))
      (unwind-protect
          (progn
            ;; Safe before mbtype-mode is enabled.
            (with-current-buffer prose-buf
              (mbtype-prose-mode 1)
              (should mbtype-prose-mode))
            (mbtype-mode 1)
            (with-current-buffer code-buf
              (insert "A中")
              (set-window-buffer (selected-window) code-buf)
              (redisplay t))
            (let* ((code-lat (with-current-buffer code-buf
                               (font-at 1 (selected-window))))
                   (code-sz (font-get code-lat :size)))
              (should (eq (font-get code-lat :family)
                          'DejaVu\ Sans\ Mono))
              (with-current-buffer prose-buf
                (insert "A中"
                        (propertize "A中" 'face 'italic)
                        (propertize "code" 'face 'fixed-pitch)
                        (propertize "Head" 'face 'outline-1))
                (set-window-buffer (selected-window) prose-buf)
                (redisplay t)
                (let ((p-lat (font-at 1 (selected-window)))
                      (p-han (font-at 2 (selected-window)))
                      (p-it-lat (font-at 3 (selected-window)))
                      (p-it-han (font-at 4 (selected-window)))
                      (p-code (font-at 5 (selected-window)))
                      (p-head (font-at 9 (selected-window))))
                  (should (eq (font-get p-lat :family)
                              'DejaVu\ Serif))
                  (should (eq (font-get p-han :family)
                              'Harano\ Aji\ Mincho))
                  (should (> (font-get p-lat :size) code-sz))
                  (should (eq (font-get p-it-lat :slant) 'italic))
                  (should (eq (font-get p-it-han :family)
                              'LXGW\ WenKai))
                  (should (eq (font-get p-it-han :slant) 'normal))
                  (should (eq (font-get p-code :family)
                              'DejaVu\ Sans\ Mono))
                  (should (> (font-get p-code :size) code-sz))
                  (should (eq (font-get p-head :family)
                              'DejaVu\ Sans)))
                (goto-char 1)
                (mbtype-describe-at-point)
                (with-current-buffer "*MBType*"
                  (let ((text (buffer-string)))
                    (should (string-match-p "prose: enabled" text))
                    (should (string-match-p
                             "Category: serif; style: regular"
                             text))))
                (mbtype-prose-mode -1)
                (redisplay t)
                (should (eq (font-get (font-at 1 (selected-window))
                                      :family)
                            'DejaVu\ Sans\ Mono)))
              ;; Code buffer remains intact on Monospace.
              (with-current-buffer code-buf
                (set-window-buffer (selected-window) code-buf)
                (redisplay t)
                (should (eq (font-get (font-at 1 (selected-window))
                                      :family)
                            'DejaVu\ Sans\ Mono)))))
        (when (get-buffer "*MBType*")
          (kill-buffer "*MBType*"))
        (when (buffer-live-p code-buf) (kill-buffer code-buf))
        (when (buffer-live-p prose-buf) (kill-buffer prose-buf))))))

(defvar org-fontify-quote-and-verse-blocks)
(defvar org-src-fontify-natively)

(ert-deftest mbtype-org-mode-maps-elements-scales-and-restores ()
  (mbtype-test--with-frame
    (require 'org)
    (skip-unless (and (list-fonts (font-spec :family "DejaVu Sans")
                                  frame 1)
                      (list-fonts (font-spec :family "DejaVu Serif")
                                  frame 1)
                      (list-fonts (font-spec :family "LXGW WenKai")
                                  frame 1)
                      (list-fonts
                       (font-spec :family "LXGW WenKai Mono")
                       frame 1)
                      (list-fonts
                       (font-spec :family "Harano Aji Mincho")
                       frame 1)))
    (setq mbtype-chinese-monospace-font
          '( :family "TsangerXuanSan02 W03"
             :italic ( :family "LXGW WenKai Mono"
                       :slant normal))
          mbtype-sans-font "DejaVu Sans"
          mbtype-serif-font "DejaVu Serif"
          mbtype-chinese-serif-font
          '( :family "Harano Aji Mincho"
             :italic ( :family "LXGW WenKai"
                       :slant normal)
             :bold-italic ( :family "LXGW WenKai"
                            :weight medium
                            :slant normal))
          mbtype-caps-font '( :family "DejaVu Sans Mono"
                              :slant normal)
          mbtype-prose-height 1.25)
    (let ((org-fontify-quote-and-verse-blocks t)
          (org-src-fontify-natively t)
          (base-sz (font-get (mbtype-test--font-at "A") :size))
          (org-buf (generate-new-buffer " *mbtype-org*"))
          (other-buf (generate-new-buffer " *mbtype-org-other*"))
          (old-cmt-inh (face-attribute 'font-lock-comment-face
                                       :inherit frame nil)))
      (unwind-protect
          (progn
            (set-face-attribute 'font-lock-comment-face frame
                                :inherit 'italic)
            (mbtype-mode 1)
            (with-current-buffer other-buf
              (org-mode)
              (insert "Plain text\n")
              (font-lock-ensure))
            (with-current-buffer org-buf
              (org-mode)
              (insert
               "#+title: Book Title\n"
               "* TODO [#A] Heading One :tag:\n"
               "Prose 中 /斜/ *bold /中/ bold* ~code~ =verb=.\n"
               "#+begin_quote\n"
               "Quote prose 中.\n"
               "#+end_quote\n"
               "#+begin_src emacs-lisp\n"
               ";; comment 中\n"
               "(message \"hi\")\n"
               "#+end_src\n"
               "| ColA  | ColB   |\n"
               "| alpha | *beta* |\n"
               "| /中/  | ~code~ |\n")
              (mbtype-org-mode 1)
              (font-lock-ensure)
              (set-window-buffer (selected-window) org-buf)
              (redisplay t)
              (let ((find (lambda (pat)
                            (goto-char (point-min))
                            (search-forward pat)
                            (match-beginning 0))))
                ;; Title and heading -> Sans.
                (should (eq (font-get (font-at (funcall find "Book")
                                               (selected-window))
                                      :family)
                            'DejaVu\ Sans))
                (should (eq (font-get
                             (font-at (funcall find "Heading")
                                      (selected-window))
                             :family)
                            'DejaVu\ Sans))
                ;; Task keyword and tag -> upright Caps.
                (let ((f-todo (font-at (funcall find "TODO")
                                       (selected-window)))
                      (f-tag (font-at (funcall find ":tag:")
                                      (selected-window))))
                  (should (eq (font-get f-todo :family)
                              'DejaVu\ Sans\ Mono))
                  (should (eq (font-get f-tag :family)
                              'DejaVu\ Sans\ Mono))
                  (should (eq (font-get f-tag :slant) 'normal)))
                ;; Prose, italic, nested bold-italic -> Serif.
                (let ((f-pr (font-at (funcall find "Prose")
                                     (selected-window)))
                      (f-nest (font-at (1+ (funcall find "/中/ bold"))
                                       (selected-window)))
                      (f-code (font-at (1+ (funcall find "~code~"))
                                       (selected-window)))
                      (f-qt (font-at (funcall find "Quote prose")
                                     (selected-window)))
                      (f-src (font-at (funcall find "message")
                                      (selected-window))))
                  (should (eq (font-get f-pr :family) 'DejaVu\ Serif))
                  (should (> (font-get f-pr :size) base-sz))
                  (should (eq (font-get f-nest :family)
                              'LXGW\ WenKai))
                  (should (eq (font-get f-nest :weight) 'medium))
                  (should (eq (font-get f-code :family)
                              'DejaVu\ Sans\ Mono))
                  (should (> (font-get f-code :size) base-sz))
                  (should (eq (font-get f-qt :family) 'DejaVu\ Serif))
                  (should (eq (font-get f-src :family)
                              'DejaVu\ Sans\ Mono))
                  (should (> (font-get f-src :size) base-sz)))
                ;; Italic-inheriting comments in src stay Monospace.
                (let ((f-cmt-l (font-at (funcall find "comment")
                                        (selected-window)))
                      (f-cmt-h (font-at (funcall find "中\n(message")
                                        (selected-window))))
                  (should (eq (font-get f-cmt-l :family)
                              'DejaVu\ Sans\ Mono))
                  (should (eq (font-get f-cmt-h :family)
                              'LXGW\ WenKai\ Mono))
                  (should (eq (font-get f-cmt-h :slant) 'normal)))
                ;; Table cells (including bold/italic) stay Monospace.
                (let ((f-tb (font-at (funcall find "alpha")
                                     (selected-window)))
                      (f-tbold (font-at (1+ (funcall find "*beta*"))
                                        (selected-window)))
                      (f-tit (font-at (1+ (funcall find "/中/  |"))
                                      (selected-window))))
                  (should (eq (font-get f-tb :family)
                              'DejaVu\ Sans\ Mono))
                  (should (eq (font-get f-tbold :family)
                              'DejaVu\ Sans\ Mono))
                  (should (eq (font-get f-tbold :weight) 'bold))
                  (should (eq (font-get f-tit :family)
                              'LXGW\ WenKai\ Mono))
                  (should (eq (font-get f-tit :slant) 'normal)))
                ;; ASCII table rows share exact pixel width.
                (let* ((r1-beg (funcall find "| ColA"))
                       (r1-end (line-end-position))
                       (r2-beg (funcall find "| alpha"))
                       (r2-end (line-end-position))
                       (w1 (car (window-text-pixel-size
                                 (selected-window) r1-beg r1-end)))
                       (w2 (car (window-text-pixel-size
                                 (selected-window) r2-beg r2-end))))
                  (should (= w1 w2)))
                ;; Diagnostics identify Caps on Org tags.
                (goto-char (funcall find ":tag:"))
                (mbtype-describe-at-point)
                (with-current-buffer "*MBType*"
                  (should (string-match-p "Category: caps"
                                          (buffer-string)))))
              (mbtype-org-mode -1)
              (should-not (bound-and-true-p mbtype-prose-mode))
              (should-not mbtype-org--cookies)
              (should-not mbtype-org--keywords-installed)
              (should-not (memq #'mbtype-org--refresh-buffers
                                mbtype-after-refresh-hook)))
            ;; Unmanaged Org buffer stays on Monospace.
            (with-current-buffer other-buf
              (set-window-buffer (selected-window) other-buf)
              (redisplay t)
              (should (eq (font-get (font-at 1 (selected-window))
                                    :family)
                          'DejaVu\ Sans\ Mono))))
        (when (frame-live-p frame)
          (set-face-attribute 'font-lock-comment-face frame
                              :inherit old-cmt-inh))
        (when (get-buffer "*MBType*")
          (kill-buffer "*MBType*"))
        (when (buffer-live-p org-buf) (kill-buffer org-buf))
        (when (buffer-live-p other-buf) (kill-buffer other-buf))))))

(ert-deftest mbtype-org-mode-prose-delegation-and-monospace-option ()
  (mbtype-test--with-frame
    (require 'org)
    (skip-unless (and (list-fonts (font-spec :family "DejaVu Sans")
                                  frame 1)
                      (list-fonts (font-spec :family "DejaVu Serif")
                                  frame 1)))
    (setq mbtype-sans-font "DejaVu Sans"
          mbtype-serif-font "DejaVu Serif"
          mbtype-prose-height 1.25)
    (let ((buf (generate-new-buffer " *mbtype-org-deleg*")))
      (unwind-protect
          (progn
            (mbtype-mode 1)
            (with-current-buffer buf
              (org-mode)
              (insert "* Heading\nBody text\n")
              (font-lock-ensure)
              (set-window-buffer (selected-window) buf)
              ;; Pre-existing prose mode must not double-scale.
              (mbtype-prose-mode 1)
              (redisplay t)
              (let ((sz-prose (font-get
                               (font-at 11 (selected-window))
                               :size)))
                (mbtype-org-mode 1)
                (redisplay t)
                (should (= sz-prose
                           (font-get (font-at 11 (selected-window))
                                     :size)))
                ;; Disabling keeps user prose mode enabled.
                (mbtype-org-mode -1)
                (should mbtype-prose-mode))
              (mbtype-prose-mode -1)
              ;; Nil mbtype-org-prose keeps body Monospace.
              (let ((mbtype-org-prose nil))
                (mbtype-org-mode 1)
                (redisplay t)
                (should-not mbtype-prose-mode)
                (should (eq (font-get (font-at 3 (selected-window))
                                      :family)
                            'DejaVu\ Sans))
                (should (eq (font-get (font-at 11 (selected-window))
                                      :family)
                            'DejaVu\ Sans\ Mono))
                (mbtype-org-mode -1))))
        (when (buffer-live-p buf) (kill-buffer buf))))))

(provide 'mbtype-tests)
;;; mbtype-tests.el ends here

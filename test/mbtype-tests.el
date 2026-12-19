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

(defun mbtype-test--advice-list (symbol)
  "Return the list of advice functions installed on SYMBOL."
  (let (result)
    (advice-mapc (lambda (fn _props) (push fn result)) symbol)
    (nreverse result)))

(defun mbtype-test--global-snapshot ()
  "Capture global face, hook, and advice state."
  (list (mbtype-test--attributes (selected-frame))
        (copy-sequence after-load-functions)
        (copy-sequence after-make-frame-functions)
        (copy-sequence delete-frame-functions)
        (copy-sequence pre-redisplay-functions)
        (copy-sequence change-major-mode-hook)
        (and (boundp 'org-agenda-finalize-hook)
             (copy-sequence (symbol-value 'org-agenda-finalize-hook)))
        (and (boundp 'org-modern-mode-hook)
             (copy-sequence (symbol-value 'org-modern-mode-hook)))
        (mbtype-test--advice-list 'enable-theme)
        (mbtype-test--advice-list 'disable-theme)
        (mbtype-test--advice-list 'face-remap-add-relative)
        (mbtype-test--advice-list 'face-remap-set-base)
        (mbtype-test--advice-list 'face-remap-reset-base)
        (mbtype-test--advice-list 'spacious-padding-set-faces)
        (mbtype-test--advice-list
         'spacious-padding-unset-invisible-dividers)
        (copy-tree (default-value 'face-remapping-alist))))

(defvar mbtype-test--before-load (mbtype-test--global-snapshot))

(require 'mbtype)
(require 'mbtype-org)
(require 'mbtype-modus)
(require 'mbtype-vertico)
(require 'mbtype-transient)
(require 'mbtype-doom-modeline)
(require 'mbtype-spacious-padding)
(require 'mbtype-org-agenda)
(require 'mbtype-org-modern)
(require 'mbtype-org-super-agenda)

(defvar mbtype-test--after-load (mbtype-test--global-snapshot))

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
            (mbtype--ui-face-sources nil)
            (mbtype-after-refresh-hook nil)
            (mbtype-mode-hook nil)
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
  "Return the actual font family for TEXT's first char under FACE."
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

(ert-deftest mbtype-passive-load-refresh-and-absent-adapters ()
  (should (equal mbtype-test--before-load mbtype-test--after-load))
  (should-not mbtype-mode)
  (should-not mbtype-after-refresh-hook)
  (let ((before (mbtype-test--global-snapshot)))
    (mbtype-refresh)
    (mbtype-rebase)
    (should-not mbtype-mode)
    (should (equal before (mbtype-test--global-snapshot))))
  (let ((before (mbtype-test--global-snapshot)))
    (unwind-protect
        (progn
          (mbtype-modus-mode 1)
          (mbtype-vertico-mode 1)
          (mbtype-transient-mode 1)
          (mbtype-doom-modeline-mode 1)
          (mbtype-spacious-padding-mode 1)
          (mbtype-org-agenda-mode 1)
          (mbtype-org-modern-mode 1)
          (mbtype-org-super-agenda-mode 1)
          (mbtype-modus-mode -1)
          (mbtype-vertico-mode -1)
          (mbtype-transient-mode -1)
          (mbtype-doom-modeline-mode -1)
          (mbtype-spacious-padding-mode -1)
          (mbtype-org-agenda-mode -1)
          (mbtype-org-modern-mode -1)
          (mbtype-org-super-agenda-mode -1)
          (should (equal before (mbtype-test--global-snapshot)))
          (should-not mbtype-after-refresh-hook)
          (should-not mbtype-mode-hook)
          (should-not (bound-and-true-p
                       modus-themes-after-load-theme-hook))
          (should-not mbtype--ui-face-sources))
      (mbtype-modus-mode -1)
      (mbtype-vertico-mode -1)
      (mbtype-transient-mode -1)
      (mbtype-doom-modeline-mode -1)
      (mbtype-spacious-padding-mode -1)
      (mbtype-org-agenda-mode -1)
      (mbtype-org-modern-mode -1)
      (mbtype-org-super-agenda-mode -1))))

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

(ert-deftest mbtype-option-validation ()
  (let ((before (mbtype-test--global-snapshot)))
    (let ((mbtype-monospace-font 17))
      (should-error (mbtype-mode 1) :type 'user-error)
      (should-not mbtype-mode)
      (should (equal before (mbtype-test--global-snapshot)))))
  (dolist (priority (list '(han) '(chinese chinese) 'chinese))
    (let ((mbtype-han-font-priority priority))
      (should-error (mbtype-mode 1) :type 'user-error)))
  (dolist (spec (list '(:unknown "DejaVu Sans")
                      '(:family "DejaVu Sans" :scale 0)
                      '(:family "DejaVu Sans" :weight "bold")
                      '(:weight bold)))
    (let ((mbtype-serif-font spec))
      (should-error (mbtype-mode 1) :type 'user-error)))
  (dolist (override (list '(("a" . "DejaVu Sans"))
                          '((bogus-script . "DejaVu Sans"))))
    (let ((mbtype-character-overrides override))
      (should-error (mbtype-mode 1) :type 'user-error)))
  (let ((mbtype-japanese-monospace-font ""))
    (should-error (mbtype-mode 1) :type 'user-error))
  (let ((mbtype-korean-monospace-fallbacks '(12)))
    (should-error (mbtype-mode 1) :type 'user-error))
  (let ((mbtype-ui-face-alist '((mode-line . unknown))))
    (should-error (mbtype-mode 1) :type 'user-error))
  (let ((mbtype-prose-height 0))
    (should-error (mbtype-mode 1) :type 'user-error)
    (with-temp-buffer
      (should-error (mbtype-prose-mode 1) :type 'user-error)
      (should-not mbtype-prose-mode)))
  (let ((mbtype-org-face-alist '((org-table . bogus))))
    (with-temp-buffer
      (should-error (mbtype-org-mode 1) :type 'user-error)
      (should-not mbtype-org-mode)
      (should-not (bound-and-true-p mbtype-prose-mode))
      (should-not mbtype-after-refresh-hook))))

(ert-deftest mbtype-lifecycle-fallback-and-global-fontset ()
  (mbtype-test--with-frame
    (set-face-attribute 'fixed-pitch frame
                        :height 1.2
                        :weight 'bold
                        :foreground "red")
    (let ((before (mbtype-test--attributes frame))
          (binding (face-attribute 'default :fontset frame))
          (global-han (fontset-font "fontset-default" ?中 t))
          (height (face-attribute 'default :height frame))
          (snap (mbtype-test--global-snapshot)))
      ;; Missing fonts preserve setup without failing.
      (let ((mbtype-monospace-font "MBType Missing Latin")
            (mbtype-chinese-monospace-font "MBType Missing Chinese")
            (mbtype-chinese-monospace-fallbacks nil))
        (mbtype-mode 1)
        (should (equal before (mbtype-test--attributes frame)))
        (mbtype-mode -1))
      ;; Normal enable applies Latin + Chinese and preserves attrs.
      (mbtype-mode 1)
      (should (equal (face-attribute 'default :family frame)
                     "DejaVu Sans Mono"))
      (should (eq (mbtype-test--family-at "Latin")
                  'DejaVu\ Sans\ Mono))
      (should (eq (mbtype-test--family-at "中文") 'TsangerXuanSan02))
      (should (= height (face-attribute 'default :height frame)))
      (dolist (pair '((:height . 1.2) (:weight . bold)
                      (:foreground . "red")))
        (should (equal (cdr pair)
                       (face-attribute 'fixed-pitch (car pair)
                                       frame))))
      (should (equal global-han
                     (fontset-font "fontset-default" ?中 t)))
      ;; Repeated refresh is idempotent and does not leak fontsets.
      (let ((after-enable (mbtype-test--attributes frame))
            (fontsets (fontset-list)))
        (dotimes (_ 2)
          (mbtype-mode 1)
          (mbtype-refresh))
        (should (equal after-enable (mbtype-test--attributes frame)))
        (should (equal fontsets (fontset-list))))
      ;; Fallback on missing primary, then disable Chinese role.
      (setq mbtype-chinese-monospace-font "MBType Missing Chinese"
            mbtype-chinese-monospace-fallbacks '("LXGW WenKai Mono"))
      (mbtype-refresh)
      (should (eq (mbtype-test--family-at "中文")
                  'LXGW\ WenKai\ Mono))
      (setq mbtype-chinese-monospace-font nil)
      (mbtype-refresh)
      (should (equal binding
                     (face-attribute 'default :fontset frame)))
      (should (equal (face-attribute 'fixed-pitch :family frame)
                     "DejaVu Sans Mono"))
      ;; Cross-foundry Latin monospace change resolves cleanly.
      (let ((mbtype-monospace-font "LXGW WenKai Mono"))
        (mbtype-refresh)
        (should (equal (face-attribute 'default :family frame)
                       "LXGW WenKai Mono")))
      ;; Disable restores baseline and all global hooks/advice.
      (mbtype-mode -1)
      (should (equal before (mbtype-test--attributes frame)))
      (should (equal global-han
                     (fontset-font "fontset-default" ?中 t)))
      (should (equal (cdr snap)
                     (cdr (mbtype-test--global-snapshot)))))))

(ert-deftest mbtype-ownership-custom-fontsets-and-rollback ()
  ;; Pre-existing custom fontset is retained untouched.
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
                       name)))))
  ;; External family and fontset edits are preserved across refresh.
  (mbtype-test--with-frame
    (mbtype-mode 1)
    (let ((later "-*-*-*-*-*-*-*-*-*-*-*-*-fontset-mbtypelater"))
      (new-fontset later nil)
      (set-face-attribute 'fixed-pitch frame
                          :family "DejaVu Serif"
                          :fontset later)
      (mbtype-refresh)
      (mbtype-mode -1)
      (should (equal (face-attribute 'fixed-pitch :family frame)
                     "DejaVu Serif"))
      (should (equal (face-attribute 'fixed-pitch :fontset frame)
                     later))))
  ;; Failed enable rolls back earlier writes cleanly.
  (mbtype-test--with-frame
    (let ((before (mbtype-test--attributes frame))
          (snap (mbtype-test--global-snapshot))
          (setter (symbol-function 'set-face-attribute))
          (fail t))
      (cl-letf (((symbol-function 'set-face-attribute)
                 (lambda (face target &rest attributes)
                   (prog1 (apply setter face target attributes)
                     (when (and fail (eq target frame)
                                (eq face 'fixed-pitch))
                       (setq fail nil)
                       (error "Face setup failed"))))))
        (should-error (mbtype-mode 1)))
      (should-not mbtype-mode)
      (should (equal before (mbtype-test--attributes frame)))
      (should (equal (cdr snap)
                     (cdr (mbtype-test--global-snapshot)))))))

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

(ert-deftest mbtype-theme-lifecycle ()
  ;; Theme change updates baseline and keeps local remappings.
  (mbtype-test--with-frame
    (mbtype-test--with-theme "DejaVu Serif"
      (setq mbtype-chinese-monospace-font
            '( :family "TsangerXuanSan02 W03"
               :italic ( :family "LXGW WenKai Mono"
                         :slant normal)))
      (mbtype-mode 1)
      (with-temp-buffer
        (face-remap-add-relative 'default '(:height 1.1))
        (enable-theme 'mbtype-test--theme)
        (should (equal (face-attribute 'default :family frame)
                       "DejaVu Sans Mono"))
        (set-window-buffer (selected-window) (current-buffer))
        (insert (propertize "中" 'face 'italic))
        (redisplay t)
        (should (eq (font-get (font-at 1 (selected-window)) :family)
                    'LXGW\ WenKai\ Mono)))
      (mbtype-mode -1)
      (should (equal (face-attribute 'default :family frame)
                     "DejaVu Serif"))))
  ;; Theme error still leaves MBType consistent.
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
                     "DejaVu Serif"))))
  ;; Disabling inside theme change keeps the theme's face.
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

(ert-deftest mbtype-multi-frame-and-scope ()
  (mbtype-test--with-frame
    (let ((initial (mbtype-test--attributes frame)))
      (mbtype-mode 1)
      (let* ((before (mbtype-test--attributes frame))
             (other (mbtype-test--make-frame "DejaVu Sans-16")))
        (should (equal before (mbtype-test--attributes frame)))
        (should (equal (face-attribute 'default :family other)
                       "DejaVu Sans Mono"))
        (should-not (= (face-attribute 'default :height frame)
                       (face-attribute 'default :height other))))
      (setq mbtype-frame-predicate #'ignore)
      (mbtype-refresh)
      (should (equal initial (mbtype-test--attributes frame))))))

(ert-deftest mbtype-cjk-scripts-priority-and-fallback ()
  (mbtype-test--with-frame
    (let ((japanese (mbtype-test--first-font
                     frame '("IPAexMincho" "Harano Aji Mincho")))
          (korean (mbtype-test--first-font
                   frame '("UnBatang" "Baekmuk Batang"))))
      (skip-unless (and japanese korean))
      (let ((native-han (mbtype-test--family-at "骨"))
            (native-tsuji (mbtype-test--family-at "辻"))
            (jp-sym (intern japanese))
            (ko-sym (intern korean)))
        (setq mbtype-chinese-monospace-fallbacks nil
              mbtype-japanese-monospace-font japanese
              mbtype-korean-monospace-font korean
              mbtype-han-font-priority '(chinese japanese korean))
        (mbtype-mode 1)
        (should (eq (mbtype-test--family-at "骨") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "、") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "ㄅ") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "あ") jp-sym))
        (should (eq (mbtype-test--family-at "한") ko-sym))
        ;; Missing glyph in Chinese falls back along priority.
        (should (eq (mbtype-test--family-at "辻") jp-sym))
        ;; Reordering priority moves shared Han and punctuation only.
        (setq mbtype-han-font-priority '(japanese chinese korean))
        (mbtype-refresh)
        (should (eq (mbtype-test--family-at "骨") jp-sym))
        (should (eq (mbtype-test--family-at "、") jp-sym))
        (should (eq (mbtype-test--family-at "ㄅ") 'TsangerXuanSan02))
        ;; Limiting priority removes cross-language fallback.
        (setq mbtype-han-font-priority '(chinese))
        (mbtype-refresh)
        (should (eq (mbtype-test--family-at "辻") native-tsuji))
        ;; Nil priority restores native Han while keeping scripts.
        (setq mbtype-han-font-priority nil)
        (mbtype-refresh)
        (should (eq (mbtype-test--family-at "骨") native-han))
        (should (eq (mbtype-test--family-at "ㄅ") 'TsangerXuanSan02))
        (should (eq (mbtype-test--family-at "あ") jp-sym))
        (should (eq (mbtype-test--family-at "한") ko-sym))))))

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
            (should-not (= (cdr i1) (cdr i2)))))))))

(ert-deftest mbtype-categories-four-styles-and-upright-cjk ()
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
                                  :weight 'medium
                                  :slant 'normal)
                       frame 1)))
    (let ((before-remaps (copy-tree
                          (default-value 'face-remapping-alist)))
          (native-it (mbtype-test--family-at "中" 'italic)))
      (setq mbtype-chinese-monospace-font
            '( :family "TsangerXuanSan02 W03"
               :italic ( :family "LXGW WenKai Mono"
                         :slant normal)
               :bold-italic ( :family "LXGW WenKai Mono"
                              :weight medium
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
      (should (stringp
               (mbtype-category-fontset 'serif 'italic frame)))
      ;; Monospace four styles + upright CJK emphasis.
      (let ((lat-bold (mbtype-test--font-at "A" 'bold))
            (lat-it (mbtype-test--font-at "A" 'italic))
            (cjk-it (mbtype-test--font-at "中" 'italic))
            (cjk-bi (mbtype-test--font-at "中" 'bold-italic)))
        (should (eq (font-get lat-bold :weight) 'bold))
        (should (memq (font-get lat-it :slant) '(italic oblique)))
        (should (eq (font-get cjk-it :family) 'LXGW\ WenKai\ Mono))
        (should (eq (font-get cjk-it :slant) 'normal))
        (should (eq (font-get cjk-bi :weight) 'medium))
        (should (eq (font-get cjk-bi :slant) 'normal)))
      ;; Serif, Sans, Caps, and emphasized Monospace in prose.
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
        (should (eq (font-get (font-at 4 (selected-window)) :family)
                    'LXGW\ WenKai))
        (should (eq (font-get (font-at 4 (selected-window)) :slant)
                    'normal))
        (should (eq (font-get (font-at 6 (selected-window)) :weight)
                    'medium))
        (should (eq (font-get (font-at 7 (selected-window)) :family)
                    'DejaVu\ Sans\ Mono))
        (should (eq (font-get (font-at 8 (selected-window)) :family)
                    'LXGW\ WenKai\ Mono))
        (should (eq (font-get (font-at 9 (selected-window)) :family)
                    'DejaVu\ Sans))
        (should (eq (font-get (font-at 10 (selected-window)) :slant)
                    'normal)))
      (mbtype-mode -1)
      (should-not (mbtype-category-fontset 'serif 'italic frame))
      (should (equal before-remaps
                     (default-value 'face-remapping-alist)))
      (should (eq (mbtype-test--family-at "中" 'italic) native-it)))))

(ert-deftest mbtype-scaling-overrides-emoji-and-icons ()
  (mbtype-test--with-frame
    (let ((emoji (mbtype-test--first-font
                  frame '("Noto Color Emoji" "Twemoji Mozilla")))
          (icon (mbtype-test--first-font
                 frame '("Symbols Nerd Font Mono"
                         "Symbols Nerd Font")))
          (sentinel (cons "MBType-User-Sentinel" 1.5)))
      (skip-unless (and emoji icon
                        (list-fonts
                         (font-spec :family "LXGW WenKai") frame 1)))
      (push sentinel face-font-rescale-alist)
      (let ((before-rescales (copy-sequence face-font-rescale-alist)))
        (setq mbtype-symbols-font "DejaVu Sans"
              mbtype-emoji-font emoji
              mbtype-character-overrides '((#x9aa8 . "LXGW WenKai")))
        (mbtype-mode 1)
        (let ((base-size (font-get (mbtype-test--font-at "中")
                                   :size)))
          (setq mbtype-chinese-monospace-font
                '( :family "TsangerXuanSan02 W03"
                   :scale 1.25))
          (mbtype-refresh)
          (should (> (font-get (mbtype-test--font-at "中") :size)
                     base-size))
          (should (memq sentinel face-font-rescale-alist)))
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
            (should (equal (list (nth 0 tone) (nth 1 tone))
                           '(10 12))))
          (should (eq (font-get (font-at 12 (selected-window))
                                :family)
                      (intern icon))))
        (mbtype-mode -1)
        (should (equal before-rescales face-font-rescale-alist))))))

(ert-deftest mbtype-diagnostics ()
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
                       "Category: monospace; style: regular" text))
              (should (string-match-p ":family: TsangerXuanSan02"
                                      text))
              (should (string-match-p "Matches Chinese primary" text))
              (should (string-match-p "U\\+4E2D" text))
              (should (string-match-p "script: han" text))
              (should (string-match-p
                       "Han priority: (chinese japanese korean)"
                       text))))
          (goto-char 3)
          (mbtype-describe-at-point)
          (with-current-buffer "*MBType*"
            (should (string-match-p "Matches override primary"
                                    (buffer-string)))))
      (when (get-buffer "*MBType*")
        (kill-buffer "*MBType*")))))

(ert-deftest mbtype-ui-faces-and-delayed-load ()
  (mbtype-test--with-frame
    (require 'outline)
    (require 'info)
    (skip-unless (and (list-fonts (font-spec :family "DejaVu Sans")
                                  frame 1)
                      (list-fonts (font-spec :family "DejaVu Serif")
                                  frame 1)
                      (list-fonts (font-spec :family "LXGW WenKai")
                                  frame 1)))
    (let* ((late (intern (format "mbtype-test-late-%d"
                                 (random 1000000))))
           (file (make-temp-file "mbtype-late-" nil ".el"))
           (vp-fam (face-attribute 'variable-pitch :family frame nil))
           (vp-inh (face-attribute 'variable-pitch
                                   :inherit frame nil))
           (ml-fam (face-attribute 'mode-line :family frame nil))
           (ml-inh (face-attribute 'mode-line :inherit frame nil))
           (o1-fnd (face-attribute 'outline-1 :foundry frame nil))
           (cg-sl (face-attribute 'completions-group-title
                                  :slant frame nil))
           (cg-fg (face-attribute 'completions-group-title
                                  :foreground frame t))
           (it1-sz (font-get (mbtype-test--font-at "A" 'info-title-1)
                             :size))
           (it4-sz (font-get (mbtype-test--font-at "A" 'info-title-4)
                             :size)))
      (unwind-protect
          (progn
            (with-temp-file file
              (insert (format "(defface %s '((t :weight bold)) %S)\n"
                              late "t")))
            (setq mbtype-sans-font "DejaVu Sans"
                  mbtype-serif-font "DejaVu Serif"
                  mbtype-chinese-serif-font "LXGW WenKai"
                  mbtype-caps-font '( :family "DejaVu Sans Mono"
                                      :slant normal)
                  mbtype-ui-face-alist
                  `((variable-pitch . serif)
                    (header-line . monospace)
                    (mode-line . caps)
                    (completions-group-title . caps)
                    (outline-1 . sans)
                    (info-title-1 . sans)
                    (info-title-4 . sans)
                    (,late . sans)))
            (set-face-attribute 'outline-1 frame :foundry "LXGW")
            (mbtype-mode 1)
            (should (eq (mbtype-test--family-at "A" 'variable-pitch)
                        'DejaVu\ Serif))
            (should (eq (mbtype-test--family-at "中" 'variable-pitch)
                        'LXGW\ WenKai))
            (should (eq (mbtype-test--family-at "A" 'header-line)
                        'DejaVu\ Sans\ Mono))
            (should (eq (mbtype-test--family-at "A" 'mode-line)
                        'DejaVu\ Sans\ Mono))
            (should (eq (font-get (mbtype-test--font-at
                                   "A" 'completions-group-title)
                                  :slant)
                        'normal))
            (should (equal (face-attribute 'completions-group-title
                                           :foreground frame t)
                           cg-fg))
            (should (eq (mbtype-test--family-at "A" 'outline-1)
                        'DejaVu\ Sans))
            (should (eq (face-attribute 'outline-1 :foundry frame nil)
                        'unspecified))
            (let ((sz1 (font-get (mbtype-test--font-at
                                  "A" 'info-title-1) :size))
                  (sz4 (font-get (mbtype-test--font-at
                                  "A" 'info-title-4) :size)))
              (should (= sz1 it1-sz))
              (should (= sz4 it4-sz))
              (should (> sz1 sz4)))
            ;; Delayed library load maps newly defined UI face.
            (should-not (facep late))
            (load file nil t)
            (should (eq (mbtype-test--family-at "A" late)
                        'DejaVu\ Sans))
            ;; External edits on owned and observed slots survive.
            (set-face-attribute 'variable-pitch frame
                                :family "DejaVu Sans")
            (set-face-attribute 'mode-line frame
                                :family "DejaVu Serif")
            (mbtype-refresh)
            (should (equal (face-attribute 'mode-line :family frame)
                           "DejaVu Serif"))
            (mbtype-mode -1)
            (should (equal (face-attribute 'variable-pitch :family
                                           frame)
                           "DejaVu Sans"))
            (should (equal (face-attribute 'mode-line :family frame)
                           "DejaVu Serif"))
            (should (equal (face-attribute 'variable-pitch :inherit
                                           frame nil)
                           vp-inh))
            (should (equal (face-attribute 'mode-line :inherit
                                           frame nil)
                           ml-inh))
            (should (equal (face-attribute 'completions-group-title
                                           :slant frame nil)
                           cg-sl))
            (should (equal (face-attribute 'outline-1 :foundry
                                           frame nil)
                           "LXGW"))
            (should (eq (face-attribute late :inherit frame nil)
                        'unspecified)))
        (when (frame-live-p frame)
          (set-face-attribute 'variable-pitch frame :family vp-fam)
          (set-face-attribute 'mode-line frame :family ml-fam)
          (set-face-attribute 'outline-1 frame :foundry o1-fnd))
        (when (file-exists-p file)
          (delete-file file))))))

(ert-deftest mbtype-prose-mode ()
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
                       :slant normal))
          mbtype-ui-face-alist '((outline-1 . sans))
          mbtype-prose-height 1.25)
    (let ((code-buf (generate-new-buffer " *mbtype-code*"))
          (prose-buf (generate-new-buffer " *mbtype-prose*")))
      (unwind-protect
          (progn
            (mbtype-mode 1)
            (with-current-buffer prose-buf
              (mbtype-prose-mode 1))
            (with-current-buffer code-buf
              (insert "A中")
              (set-window-buffer (selected-window) code-buf)
              (redisplay t))
            (let ((code-sz (with-current-buffer code-buf
                             (font-get (font-at 1 (selected-window))
                                       :size)))
                  (code-han (with-current-buffer code-buf
                              (font-get (font-at 2 (selected-window))
                                        :family))))
              (with-current-buffer prose-buf
                (insert "A中"
                        (propertize "A中" 'face 'italic)
                        (propertize "code中" 'face 'fixed-pitch)
                        (propertize "Head" 'face 'outline-1))
                (set-window-buffer (selected-window) prose-buf)
                (redisplay t)
                (let ((p-lat (font-at 1 (selected-window)))
                      (p-han (font-at 2 (selected-window)))
                      (p-it-han (font-at 4 (selected-window)))
                      (p-code (font-at 5 (selected-window)))
                      (p-code-han (font-at 9 (selected-window)))
                      (p-head (font-at 10 (selected-window))))
                  (should (eq (font-get p-lat :family)
                              'DejaVu\ Serif))
                  (should (eq (font-get p-han :family)
                              'Harano\ Aji\ Mincho))
                  (should (> (font-get p-lat :size) code-sz))
                  (should (eq (font-get p-it-han :family)
                              'LXGW\ WenKai))
                  (should (eq (font-get p-it-han :slant) 'normal))
                  (should (eq (font-get p-code :family)
                              'DejaVu\ Sans\ Mono))
                  (should (eq (font-get p-code-han :family) code-han))
                  (should (> (font-get p-code :size) code-sz))
                  (should (eq (font-get p-head :family)
                              'DejaVu\ Sans)))
                (mbtype-prose-mode -1)
                (redisplay t)
                (should (eq (font-get (font-at 1 (selected-window))
                                      :family)
                            'DejaVu\ Sans\ Mono)))
              (with-current-buffer code-buf
                (set-window-buffer (selected-window) code-buf)
                (redisplay t)
                (should (eq (font-get (font-at 1 (selected-window))
                                      :family)
                            'DejaVu\ Sans\ Mono)))))
        (when (buffer-live-p code-buf) (kill-buffer code-buf))
        (when (buffer-live-p prose-buf) (kill-buffer prose-buf))))))

(defvar org-fontify-quote-and-verse-blocks)
(defvar org-src-fontify-natively)

(ert-deftest mbtype-org-mode ()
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
          (org-buf (generate-new-buffer "*mbtype-org-test*"))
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
               "* TODO [#A] Heading *Bold* One :tag:\n"
               "Prose 中 /斜/ *bold /中/ bold* ~code~.\n"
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
                ;; Headings and emphasis -> Sans; tags -> Caps.
                (should (eq (font-get
                             (font-at (funcall find "Heading")
                                      (selected-window))
                             :family)
                            'DejaVu\ Sans))
                (should (eq (font-get
                             (font-at (1+ (funcall find "*Bold*"))
                                      (selected-window))
                             :family)
                            'DejaVu\ Sans))
                (let ((f-tag (font-at (funcall find ":tag:")
                                      (selected-window))))
                  (should (eq (font-get f-tag :family)
                              'DejaVu\ Sans\ Mono))
                  (should (eq (font-get f-tag :slant) 'normal)))
                ;; Prose, nested bold-italic, quote -> Serif;
                ;; inline code and src -> scaled Monospace.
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
                              'DejaVu\ Sans\ Mono)))
                ;; Italic-inheriting comments in src stay Monospace.
                (let ((f-cmt (font-at (funcall find "中\n(message")
                                      (selected-window))))
                  (should (eq (font-get f-cmt :family)
                              'LXGW\ WenKai\ Mono))
                  (should (eq (font-get f-cmt :slant) 'normal)))
                ;; Table emphasis stays Monospace and rows align.
                (let ((f-tbold (font-at (1+ (funcall find "*beta*"))
                                        (selected-window)))
                      (f-tit (font-at (1+ (funcall find "/中/  |"))
                                      (selected-window)))
                      (r1-beg (funcall find "| ColA"))
                      (r1-end (line-end-position))
                      (r2-beg (funcall find "| alpha"))
                      (r2-end (line-end-position)))
                  (should (eq (font-get f-tbold :family)
                              'DejaVu\ Sans\ Mono))
                  (should (eq (font-get f-tit :family)
                              'LXGW\ WenKai\ Mono))
                  (let ((w1 (car (window-text-pixel-size
                                  (selected-window) r1-beg r1-end)))
                        (w2 (car (window-text-pixel-size
                                  (selected-window) r2-beg r2-end))))
                    (should (= w1 w2))))
                ;; Refresh preserves Org face remappings cleanly.
                (mbtype-refresh)
                (font-lock-ensure)
                (redisplay t)
                (should (eq (font-get
                             (font-at (funcall find "Heading")
                                      (selected-window))
                             :family)
                            'DejaVu\ Sans))
                ;; Nil mbtype-monospace-font still keeps code out of
                ;; Serif prose.
                (let ((mbtype-monospace-font nil))
                  (mbtype-refresh)
                  (redisplay t)
                  (should-not
                   (eq (font-get (font-at (1+ (funcall find "~code~"))
                                          (selected-window))
                                 :family)
                       'DejaVu\ Serif)))
                (mbtype-refresh)
                ;; Disable restores buffer cleanly.
                (mbtype-org-mode -1)
                (redisplay t)
                (should-not (bound-and-true-p mbtype-prose-mode))
                (should (eq (font-get
                             (font-at (funcall find "Prose")
                                      (selected-window))
                             :family)
                            'DejaVu\ Sans\ Mono))
                ;; Pre-existing prose mode is preserved, not rescaled.
                (mbtype-prose-mode 1)
                (redisplay t)
                (let ((sz (font-get (font-at (funcall find "Prose")
                                             (selected-window))
                                    :size)))
                  (mbtype-org-mode 1)
                  (redisplay t)
                  (should (= sz (font-get
                                 (font-at (funcall find "Prose")
                                          (selected-window))
                                 :size)))
                  (mbtype-org-mode -1)
                  (should mbtype-prose-mode))
                ;; Manual prose toggle re-fontifies across refresh.
                (mbtype-org-mode 1)
                (font-lock-ensure)
                (mbtype-prose-mode -1)
                (mbtype-refresh)
                (font-lock-ensure)
                (redisplay t)
                (should-not mbtype-prose-mode)
                (should-not
                 (eq (font-get
                      (font-at (1+ (funcall find "/中/ bold"))
                               (selected-window))
                      :family)
                     'LXGW\ WenKai))
                (mbtype-org-mode -1)
                ;; Nil mbtype-org-prose keeps body Monospace.
                (let ((mbtype-org-prose nil))
                  (mbtype-org-mode 1)
                  (redisplay t)
                  (should-not mbtype-prose-mode)
                  (should (eq (font-get
                               (font-at (funcall find "Prose")
                                        (selected-window))
                               :family)
                              'DejaVu\ Sans\ Mono))
                  (mbtype-org-mode -1))))
            ;; Unmanaged Org buffer remains Monospace.
            (with-current-buffer other-buf
              (set-window-buffer (selected-window) other-buf)
              (redisplay t)
              (should (eq (font-get (font-at 1 (selected-window))
                                    :family)
                          'DejaVu\ Sans\ Mono))))
        (when (frame-live-p frame)
          (set-face-attribute 'font-lock-comment-face frame
                              :inherit old-cmt-inh))
        (when (buffer-live-p org-buf) (kill-buffer org-buf))
        (when (buffer-live-p other-buf) (kill-buffer other-buf))))))

(defvar modus-themes-after-load-theme-hook nil)
(defvar doom-modeline-mode nil)
(declare-function spacious-padding-set-faces
                  "spacious-padding" (&rest _))
(declare-function spacious-padding-unset-invisible-dividers
                  "spacious-padding" (&rest _))

(ert-deftest mbtype-frame-adapters ()
  (mbtype-test--with-frame
    (skip-unless (list-fonts (font-spec :family "DejaVu Sans")
                             frame 1))
    (setq mbtype-sans-font "DejaVu Sans"
          mbtype-ui-face-alist '((mode-line . sans)))
    (let ((orig-bg (face-attribute 'mode-line :background frame nil))
          (orig-box (face-attribute 'mode-line :box frame nil))
          (orig-inh (face-attribute 'mode-line :inherit frame nil))
          (cache-resets 0)
          (bar-refreshes 0)
          (bar-frame nil)
          (doom-modeline-mode t)
          extra)
      (unwind-protect
          (cl-letf (((symbol-function
                      'doom-modeline--reset-font-height-cache)
                     (lambda (&rest _) (cl-incf cache-resets)))
                    ((symbol-function 'doom-modeline-refresh-bars)
                     (lambda ()
                       (cl-incf bar-refreshes)
                       (setq bar-frame (selected-frame))))
                    ((symbol-function 'spacious-padding-set-faces)
                     (lambda (&rest _)
                       (set-face-attribute 'mode-line frame
                                           :box '(:line-width 4)
                                           :inherit 'unspecified)))
                    ((symbol-function
                      'spacious-padding-unset-invisible-dividers)
                     (lambda (&rest _)
                       (set-face-attribute 'mode-line frame
                                           :box 'unspecified
                                           :inherit 'unspecified))))
            (mbtype-modus-mode 1)
            (mbtype-doom-modeline-mode 1)
            (mbtype-spacious-padding-mode 1)
            ;; Not yet synced while mbtype-mode is disabled.
            (should (= cache-resets 0))
            (mbtype-mode 1)
            ;; Synced exactly once on enable.
            (should (= cache-resets 1))
            (should (= bar-refreshes 1))
            ;; Modus after-load hook rebases updated theme attrs.
            (let ((modus-themes-after-load-theme-hook
                   (cons (lambda ()
                           (set-face-attribute 'mode-line frame
                                               :background "linen"
                                               :inherit 'unspecified))
                         modus-themes-after-load-theme-hook)))
              (run-hooks 'modus-themes-after-load-theme-hook))
            (should (equal (face-attribute 'mode-line
                                           :background frame)
                           "linen"))
            (should (eq (mbtype-test--family-at "A" 'mode-line)
                        'DejaVu\ Sans))
            ;; Spacious-padding set and unset preserve MBType faces.
            (funcall 'spacious-padding-set-faces)
            (should (equal (face-attribute 'mode-line :box frame nil)
                           '(:line-width 4)))
            (should (eq (mbtype-test--family-at "A" 'mode-line)
                        'DejaVu\ Sans))
            (funcall 'spacious-padding-unset-invisible-dividers)
            (should (eq (face-attribute 'mode-line :box frame nil)
                        'unspecified))
            (should (eq (mbtype-test--family-at "A" 'mode-line)
                        'DejaVu\ Sans))
            ;; New graphical frame syncs doom-modeline after setup.
            (let ((before-frame cache-resets))
              (setq extra (mbtype-test--make-frame))
              (should (= cache-resets (1+ before-frame)))
              (should (eq bar-frame extra)))
            (let ((before-disable cache-resets))
              (mbtype-mode -1)
              (should (= cache-resets (1+ before-disable))))
            (should (equal (face-attribute 'mode-line
                                           :background frame)
                           "linen"))
            (should (eq (face-attribute 'mode-line :inherit frame nil)
                        'unspecified)))
        (when (frame-live-p extra)
          (delete-frame extra))
        (mbtype-modus-mode -1)
        (mbtype-doom-modeline-mode -1)
        (mbtype-spacious-padding-mode -1)
        (when (frame-live-p frame)
          (set-face-attribute 'mode-line frame
                              :background orig-bg
                              :box orig-box
                              :inherit orig-inh))))))

(ert-deftest mbtype-ui-face-adapters ()
  (mbtype-test--with-frame
    (skip-unless (and (list-fonts (font-spec :family "DejaVu Sans")
                                  frame 1)
                      (list-fonts (font-spec :family "DejaVu Serif")
                                  frame 1)))
    (let* ((v-title (intern (format "mbtype-test-vtitle-%d"
                                    (random 1000000))))
           (t-head (intern (format "mbtype-test-thead-%d"
                                   (random 1000000))))
           (om-lbl (intern (format "mbtype-test-om-lbl-%d"
                                   (random 1000000))))
           (om-tag (intern (format "mbtype-test-om-tag-%d"
                                   (random 1000000))))
           (om-dat (intern (format "mbtype-test-om-dat-%d"
                                   (random 1000000))))
           (om-sym (intern (format "mbtype-test-om-sym-%d"
                                   (random 1000000))))
           (oa-str (intern (format "mbtype-test-oa-str-%d"
                                   (random 1000000))))
           (osa-hdr (intern (format "mbtype-test-osa-hdr-%d"
                                    (random 1000000))))
           (file (make-temp-file "mbtype-adapters-" nil ".el"))
           (mbtype-vertico-face-alist (list (cons v-title 'caps)))
           (mbtype-transient-face-alist (list (cons t-head 'sans)))
           (mbtype-org-agenda-face-alist (list (cons oa-str 'sans)))
           (mbtype-org-modern-face-alist
            (list (cons om-tag 'caps) (cons om-dat 'monospace)))
           (mbtype-org-super-agenda-face-alist
            (list (cons osa-hdr 'caps))))
      (unwind-protect
          (progn
            (with-temp-file file
              (insert
               (format "(defface %s '((t :slant italic)) %S)\n"
                       v-title "v")
               (format "(defface %s '((t :weight bold)) %S)\n"
                       t-head "t")
               (format "(defface %s '((t :height 0.8 :box t)) %S)\n"
                       om-lbl "l")
               (format
                "(defface %s '((t :inherit %s :weight bold)) %S)\n"
                om-tag om-lbl "tag")
               (format "(defface %s '((t :inherit %s)) %S)\n"
                       om-dat om-lbl "dat")
               (format "(defface %s '((t :family %S)) %S)\n"
                       om-sym "DejaVu Serif" "sym")
               (format
                "(defface %s '((t :weight bold :underline t)) %S)\n"
                oa-str "oa")
               (format
                "(defface %s '((t :inherit %s :slant italic)) %S)\n"
                osa-hdr oa-str "osa")))
            (setq mbtype-sans-font "DejaVu Sans"
                  mbtype-serif-font "DejaVu Serif"
                  mbtype-caps-font '( :family "DejaVu Sans"
                                      :slant normal))
            (mbtype-mode 1)
            (mbtype-vertico-mode 1)
            (mbtype-transient-mode 1)
            (mbtype-org-agenda-mode 1)
            (mbtype-org-modern-mode 1)
            (mbtype-org-super-agenda-mode 1)
            ;; Delayed load maps all adapters with styles.
            (load file nil t)
            (should (eq (font-get (mbtype-test--font-at "A" v-title)
                                  :slant)
                        'normal))
            (should (eq (mbtype-test--family-at "A" t-head)
                        'DejaVu\ Sans))
            (should (eq (mbtype-test--family-at "A" oa-str)
                        'DejaVu\ Sans))
            (should (eq (car (face-attribute osa-hdr :inherit
                                             frame nil))
                        (mbtype-category-face 'caps 'bold-italic)))
            (should (eq (font-get (mbtype-test--font-at "A" osa-hdr)
                                  :slant)
                        'normal))
            (should (eq (font-get (mbtype-test--font-at "A" osa-hdr)
                                  :weight)
                        'bold))
            (should (face-attribute osa-hdr :underline frame t))
            (should (eq (font-get (mbtype-test--font-at "A" om-tag)
                                  :weight)
                        'bold))
            (should (eq (mbtype-test--family-at "A" om-tag)
                        'DejaVu\ Sans))
            (should (eq (mbtype-test--family-at "A" om-dat)
                        'DejaVu\ Sans\ Mono))
            (should (eq (mbtype-test--family-at "A" om-sym)
                        'DejaVu\ Serif))
            (should (face-attribute om-tag :box frame t))
            ;; Editing adapter face alist + refresh applies live.
            (setq mbtype-vertico-face-alist
                  (list (cons v-title 'serif)))
            (mbtype-refresh)
            (should (eq (mbtype-test--family-at "A" v-title)
                        'DejaVu\ Serif))
            ;; External edit on owned :inherit survives disable.
            (set-face-attribute t-head frame :inherit 'italic)
            (mbtype-transient-mode -1)
            (should (eq (face-attribute t-head :inherit frame nil)
                        'italic))
            ;; Independent disable restores remaining adapters.
            (mbtype-vertico-mode -1)
            (should (eq (face-attribute v-title :slant frame nil)
                        'italic))
            (mbtype-org-agenda-mode -1)
            (should (eq (face-attribute oa-str :inherit frame nil)
                        'unspecified))
            (should (eq (font-get (mbtype-test--font-at "A" osa-hdr)
                                  :slant)
                        'normal))
            (mbtype-org-super-agenda-mode -1)
            (should (eq (face-attribute osa-hdr :inherit frame nil)
                        oa-str))
            (should (eq (face-attribute osa-hdr :slant frame nil)
                        'italic))
            (mbtype-org-modern-mode -1)
            (should (eq (face-attribute om-tag :inherit frame nil)
                        om-lbl)))
        (mbtype-vertico-mode -1)
        (mbtype-transient-mode -1)
        (mbtype-org-agenda-mode -1)
        (mbtype-org-modern-mode -1)
        (mbtype-org-super-agenda-mode -1)
        (when (file-exists-p file)
          (delete-file file))))))

(defvar hl-line-overlay)
(defvar org-modern-mode)
(declare-function hl-line-highlight "hl-line" ())

(ert-deftest mbtype-org-modern-heading-align-and-hl-line ()
  (mbtype-test--with-frame
    (require 'org)
    (require 'hl-line)
    (skip-unless (list-fonts (font-spec :family "DejaVu Sans")
                             frame 1))
    (let* ((buf (generate-new-buffer "*mbtype-om-special*"))
           (old-l1 (face-attribute 'org-level-1 :height frame nil))
           (old-hl (face-attribute 'hl-line :background frame nil))
           (old-def (face-attribute 'default :background frame nil))
           (created-lbl (not (facep 'org-modern-label)))
           (created-tag (not (facep 'org-modern-tag)))
           (created-todo (not (facep 'org-modern-todo))))
      (unless (facep 'org-modern-label)
        (make-face 'org-modern-label))
      (unless (facep 'org-modern-tag)
        (make-face 'org-modern-tag))
      (unless (facep 'org-modern-todo)
        (make-face 'org-modern-todo))
      (let ((old-lbl-ht (face-attribute 'org-modern-label
                                        :height frame nil))
            (old-lbl-box (face-attribute 'org-modern-label
                                         :box frame nil))
            (old-tag-bg (face-attribute 'org-modern-tag
                                        :background frame nil))
            (old-tag-inh (face-attribute 'org-modern-tag
                                         :inherit frame nil))
            (old-todo-inv (face-attribute 'org-modern-todo
                                          :inverse-video frame nil))
            (old-todo-inh (face-attribute 'org-modern-todo
                                          :inherit frame nil))
            (mock-om
             (lambda (limit)
               (when (re-search-forward "^\\* NEXT " limit t)
                 (put-text-property
                  3 4 'display #(" N" 1 2 (cursor t)))
                 (put-text-property
                  3 7 'face
                  '(((:inherit mbtype-caps-bold-face
                               :background "#ccdfff"))
                    org-modern-label))
                 (put-text-property 8 13 'face 'org-modern-todo)
                 (put-text-property 14 19 'face 'org-modern-tag))
               nil))
            (badge-ov-at
             (lambda (pos)
               (cl-find-if
                (lambda (ov)
                  (and (not (eq ov hl-line-overlay))
                       (overlay-get ov 'face)))
                (overlays-at pos)))))
        (unwind-protect
            (progn
              (set-face-attribute 'default frame
                                  :background "#ffffff")
              (set-face-attribute 'hl-line frame
                                  :background "#dae5ec")
              (set-face-attribute 'org-level-1 frame :height 1.3)
              (set-face-attribute
               'org-modern-label frame
               :height 0.8
               :box '(:color "#ffffff" :line-width (-1 . -2)))
              (set-face-attribute 'org-modern-tag frame
                                  :inherit 'org-modern-label
                                  :background "#f4d098")
              (set-face-attribute 'org-modern-todo frame
                                  :inherit 'org-modern-label
                                  :inverse-video t)
              (setq mbtype-sans-font "DejaVu Sans"
                    mbtype-caps-font "DejaVu Sans")
              (mbtype-mode 1)
              (mbtype-org-modern-mode 1)
              (with-current-buffer buf
                (org-mode)
                (setq-local org-modern-mode t)
                (setq-local font-lock-extra-managed-props
                            (cons 'display
                                  font-lock-extra-managed-props))
                (insert "* NEXT Title :tag:\nPlain line\n")
                (font-lock-add-keywords nil `((,mock-om)) 'append)
                (run-hooks 'org-modern-mode-hook)
                (font-lock-flush)
                (font-lock-ensure)
                ;; Heading badge alignment wraps display specs.
                (let ((d0 (get-text-property 3 'display))
                      (d1 (get-text-property 4 'display))
                      (dt (get-text-property 14 'display)))
                  (should (stringp d0))
                  (should (equal d0 " N"))
                  (should (eq (car-safe
                               (get-text-property 0 'display d0))
                              'raise))
                  (should (get-text-property 1 'cursor d0))
                  (should (eq (car-safe d1) 'raise))
                  (should (eq (car-safe dt) 'raise)))
                ;; Agenda finalization strips leaked heading raises.
                (let ((copied (buffer-substring 3 19)))
                  (with-temp-buffer
                    (insert (propertize
                             " " 'display '(space :align-to 14))
                            copied "\n" copied)
                    (let ((line2 (+ 3 (length copied))))
                      ;; Simulate org-modern-agenda running earlier.
                      (put-text-property
                       line2 (1+ line2) 'display
                       #(" N" 1 2 (cursor t)))
                      (setq buffer-read-only t)
                      (run-hooks 'org-agenda-finalize-hook)
                      (should (equal (get-text-property 1 'display)
                                     '(space :align-to 14)))
                      (should-not (get-text-property 2 'display))
                      (should-not (get-text-property 3 'display))
                      (should-not (get-text-property 13 'display))
                      (should-not
                       (get-text-property
                        2 'mbtype-org-modern-raised))
                      (should
                       (equal-including-properties
                        (get-text-property line2 'display)
                        #(" N" 1 2 (cursor t))))
                      (should-not
                       (get-text-property (1+ line2) 'display))
                      (should-not
                       (get-text-property
                        line2 'mbtype-org-modern-raised)))))
                ;; hl-line overlays preserve badge bg and blend box.
                (set-window-buffer (selected-window) buf)
                (hl-line-mode 1)
                (goto-char (point-min))
                (hl-line-highlight)
                ;; Cons-cell priority and dotted face specs work.
                (overlay-put hl-line-overlay 'priority '(nil . 100))
                (put-text-property
                 19 20 'face '(foreground-color . "red"))
                (run-hook-with-args
                 'pre-redisplay-functions (selected-window))
                (let* ((ov-next (funcall badge-ov-at 3))
                       (ov-todo (funcall badge-ov-at 8))
                       (ov-tag (funcall badge-ov-at 14))
                       (fn-next (and ov-next
                                     (overlay-get ov-next 'face)))
                       (fn-todo (and ov-todo
                                     (overlay-get ov-todo 'face)))
                       (fn-tag (and ov-tag
                                    (overlay-get ov-tag 'face))))
                  (should (equal (overlay-get ov-next 'priority)
                                 '(nil . 101)))
                  (should (equal (plist-get fn-next :background)
                                 "#ccdfff"))
                  (should (equal (plist-get fn-todo :background)
                                 "#ffffff"))
                  (should (equal (plist-get fn-tag :background)
                                 "#f4d098"))
                  (should (equal (plist-get
                                  (plist-get fn-next :box) :color)
                                 "#dae5ec")))
                ;; Property updates refresh cached badge overlays.
                (put-text-property
                 3 7 'face
                 '((:background "#b3fabf") org-modern-label))
                (run-hook-with-args
                 'pre-redisplay-functions (selected-window))
                (should (equal (plist-get
                                (overlay-get
                                 (funcall badge-ov-at 3) 'face)
                                :background)
                               "#b3fabf"))
                ;; Moving to plain line clears prior badge overlays.
                (forward-line 1)
                (hl-line-highlight)
                (run-hook-with-args
                 'pre-redisplay-functions (selected-window))
                (should-not
                 (cl-some (lambda (ov)
                            (and (not (eq ov hl-line-overlay))
                                 (overlay-get ov 'face)))
                          (overlays-in (point-min) (point-max))))
                ;; Disabling restores display and cleans overlays.
                (goto-char (point-min))
                (hl-line-highlight)
                (run-hook-with-args
                 'pre-redisplay-functions (selected-window))
                (should (funcall badge-ov-at 3))
                (mbtype-org-modern-mode -1)
                (should-not (get-text-property 3 'display))
                (should-not (get-text-property 4 'display))
                (should-not
                 (get-text-property 3 'mbtype-org-modern-raised))
                (should-not
                 (get-text-property 4 'mbtype-org-modern-raised))
                (font-lock-ensure)
                (should-not (get-text-property 4 'display))
                (should
                 (equal-including-properties
                  (get-text-property 3 'display)
                  #(" N" 1 2 (cursor t))))
                (should-not
                 (cl-some (lambda (ov)
                            (and (not (eq ov hl-line-overlay))
                                 (overlay-get ov 'face)))
                          (overlays-in (point-min) (point-max))))
                ;; Major-mode change clears overlays cleanly.
                (mbtype-org-modern-mode 1)
                (run-hook-with-args
                 'pre-redisplay-functions (selected-window))
                (should (funcall badge-ov-at 3))
                (run-hooks 'change-major-mode-hook)
                (should-not
                 (cl-some (lambda (ov)
                            (and (not (eq ov hl-line-overlay))
                                 (overlay-get ov 'face)))
                          (overlays-in (point-min) (point-max))))))
          (mbtype-org-modern-mode -1)
          (when (buffer-live-p buf) (kill-buffer buf))
          (when (frame-live-p frame)
            (set-face-attribute 'org-level-1 frame :height old-l1)
            (set-face-attribute 'hl-line frame :background old-hl)
            (set-face-attribute 'default frame :background old-def)
            (unless created-lbl
              (set-face-attribute 'org-modern-label frame
                                  :height old-lbl-ht
                                  :box old-lbl-box))
            (unless created-tag
              (set-face-attribute 'org-modern-tag frame
                                  :background old-tag-bg
                                  :inherit old-tag-inh))
            (unless created-todo
              (set-face-attribute 'org-modern-todo frame
                                  :inverse-video old-todo-inv
                                  :inherit old-todo-inh))))))))

(provide 'mbtype-tests)
;;; mbtype-tests.el ends here

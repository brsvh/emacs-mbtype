;;; mbtype.el --- Typography for Emacs -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Bingshan Chang

;; Author: Bingshan Chang <chang@bingshan.org>
;; Keywords: faces
;; Version: 0.1.0
;; Package-Requires: ((emacs "29.1"))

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

;; Enable `mbtype-mode' to configure Latin and CJK typography across
;; font categories (`monospace', `sans', `serif', `caps'), native UI
;; and heading faces, shared Han priority, Symbols, Emoji, and
;; character overrides.  Enable `mbtype-prose-mode' in individual
;; buffers for Serif prose with proportional inline Monospace.  Fonts
;; must be installed separately.

;;; Code:

(require 'cl-lib)
(require 'face-remap)
(require 'fontset)
(require 'subr-x)

(defgroup mbtype nil
  "Typography with MB Type fonts."
  :group 'faces
  :prefix "mbtype-")

(defvar mbtype--font-spec-type
  '(choice (const :tag "Disabled" nil)
           (string :tag "Font family")
           (plist :tag "Style specification"))
  "Customization widget type for role font specifications.")

(defvar mbtype--fallback-list-type
  '(repeat (choice (string :tag "Font family")
                   (plist :tag "Font specification")))
  "Customization widget type for fallback font lists.")

(defcustom mbtype-monospace-font "Triplicate A Code"
  "Latin monospace font specification, or nil to leave it unchanged.
Accepts a font family string or a plist with keys `:family',
`:weight', `:slant', `:width', `:foundry', `:scale', `:fallbacks',
and per-style overrides `:regular', `:bold', `:italic', and
`:bold-italic'."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-chinese-monospace-font
  '( :family "寒蝉锦书宋Text"
     :slant normal
     :bold ( :family "寒蝉锦书宋"
             :weight bold
             :slant normal)
     :italic ( :family "LXGW WenKai Mono GB"
               :slant normal
               :fallbacks (( :family "LXGW WenKai Mono"
                             :slant normal)))
     :bold-italic ( :family "LXGW WenKai Mono GB"
                    :weight medium
                    :slant normal
                    :fallbacks (( :family "LXGW WenKai Mono"
                                  :weight medium
                                  :slant normal))))
  "Chinese monospace font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-chinese-monospace-fallbacks
  '("LXGW Neo ZhiSong" "LXGW WenKai Mono GB" "LXGW WenKai Mono")
  "Chinese monospace fallbacks tried after the primary setting.
This list is inactive when `mbtype-chinese-monospace-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-japanese-monospace-font
  '( :family "寒蝉锦书明朝JP"
     :slant normal
     :bold ( :weight bold)
     :italic ( :family "Klee"
               :weight medium
               :slant normal
               :fallbacks (( :family "Fusion Kai J"
                             :weight semi-bold
                             :slant normal)))
     :bold-italic ( :family "Klee"
                    :weight semi-bold
                    :slant normal
                    :fallbacks (( :family "Fusion Kai J"
                                  :weight semi-bold
                                  :slant normal))))
  "Japanese monospace font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-japanese-monospace-fallbacks
  '("GenYoMin2 JP" "Fusion Kai J")
  "Japanese monospace fallbacks tried after the primary setting.
This list is inactive when `mbtype-japanese-monospace-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-korean-monospace-font
  '( :family "KoPubBatang"
     :weight medium
     :slant normal
     :bold ( :weight bold)
     :italic ( :family "LXGW WenKai Mono KR"
               :slant normal)
     :bold-italic ( :family "LXGW WenKai Mono KR"
                    :weight medium
                    :slant normal))
  "Korean monospace font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-korean-monospace-fallbacks
  '("MaruBuri" "LXGW WenKai Mono KR")
  "Korean monospace fallbacks tried after the primary setting.
This list is inactive when `mbtype-korean-monospace-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-sans-font
  '( :family "Concourse 4"
     :bold ( :weight semi-bold)
     :bold-italic ( :weight semi-bold
                    :slant italic))
  "Latin sans-serif font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-chinese-sans-font
  '( :family "LXGW 975 Hei SC"
     :slant normal
     :bold ( :weight bold)
     :italic ( :family "ChillRoundF"
               :slant normal)
     :bold-italic ( :family "ChillRoundF"
                    :weight bold
                    :slant normal))
  "Chinese sans-serif font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-chinese-sans-fallbacks
  '("LXGW Neo XiHei Screen")
  "Chinese sans-serif fallbacks tried after the primary setting.
This list is inactive when `mbtype-chinese-sans-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-japanese-sans-font
  '( :family "GenKiGothic2 JP"
     :slant normal
     :bold ( :weight bold)
     :italic ( :family "GenSenRounded2 JP"
               :slant normal)
     :bold-italic ( :family "GenSenRounded2 JP"
                    :weight bold
                    :slant normal))
  "Japanese sans-serif font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-japanese-sans-fallbacks
  '("GenYoGothic2 JP")
  "Japanese sans-serif fallbacks tried after the primary setting.
This list is inactive when `mbtype-japanese-sans-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-korean-sans-font
  '( :family "KoPubDotum"
     :weight medium
     :slant normal
     :bold ( :weight bold)
     :italic ( :family "조선굴림체"
               :slant normal)
     :bold-italic ( :family "조선굴림체"
                    :slant normal))
  "Korean sans-serif font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-korean-sans-fallbacks
  '("NanumSquare Neo")
  "Korean sans-serif fallbacks tried after the primary setting.
This list is inactive when `mbtype-korean-sans-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-serif-font "Equity A"
  "Latin serif font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-chinese-serif-font
  '( :family "寒蝉锦书宋Text"
     :slant normal
     :bold ( :family "寒蝉锦书宋"
             :weight bold
             :slant normal)
     :italic ( :family "ChillKai"
               :slant normal
               :fallbacks (( :family "LXGW WenKai GB"
                             :slant normal)
                           ( :family "LXGW WenKai"
                             :slant normal)))
     :bold-italic ( :family "ChillKai"
                    :slant normal
                    :fallbacks (( :family "LXGW WenKai GB"
                                  :weight medium
                                  :slant normal)
                                ( :family "LXGW WenKai"
                                  :weight medium
                                  :slant normal))))
  "Chinese serif font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-chinese-serif-fallbacks
  '("LXGW Neo ZhiSong" "LXGW WenKai GB" "LXGW WenKai")
  "Chinese serif fallbacks tried after the primary setting.
This list is inactive when `mbtype-chinese-serif-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-japanese-serif-font
  '( :family "寒蝉锦书明朝JP"
     :slant normal
     :bold ( :weight bold)
     :italic ( :family "YuKyokasho Yoko"
               :weight medium
               :slant normal
               :fallbacks (( :family "Fusion Kai J"
                             :weight semi-bold
                             :slant normal)))
     :bold-italic ( :family "YuKyokasho Yoko"
                    :weight bold
                    :slant normal
                    :fallbacks (( :family "Fusion Kai J"
                                  :weight semi-bold
                                  :slant normal))))
  "Japanese serif font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-japanese-serif-fallbacks
  '("GenYoMin2 JP" "Fusion Kai J")
  "Japanese serif fallbacks tried after the primary setting.
This list is inactive when `mbtype-japanese-serif-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-korean-serif-font
  '( :family "KoPubBatang"
     :weight medium
     :slant normal
     :bold ( :weight bold)
     :italic ( :family "조선궁서체"
               :slant normal)
     :bold-italic ( :family "조선궁서체"
                    :slant normal))
  "Korean serif font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-korean-serif-fallbacks
  '("MaruBuri")
  "Korean serif fallbacks tried after the primary setting.
This list is inactive when `mbtype-korean-serif-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-caps-font
  '( :family "Triplicate A Code Caps"
     :slant normal)
  "Latin caps font specification, or nil to leave it alone.
Caps stays upright by default."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-chinese-caps-font
  '( :family "寒蝉锦书宋Text"
     :slant normal
     :bold ( :family "寒蝉锦书宋"
             :weight bold
             :slant normal)
     :bold-italic ( :family "寒蝉锦书宋"
                    :weight bold
                    :slant normal))
  "Chinese caps font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-chinese-caps-fallbacks
  '("LXGW Neo ZhiSong")
  "Chinese caps fallbacks tried after the primary setting.
This list is inactive when `mbtype-chinese-caps-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-japanese-caps-font
  '( :family "寒蝉锦书明朝JP"
     :slant normal
     :bold ( :weight bold)
     :bold-italic ( :weight bold))
  "Japanese caps font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-japanese-caps-fallbacks
  '("GenYoMin2 JP")
  "Japanese caps fallbacks tried after the primary setting.
This list is inactive when `mbtype-japanese-caps-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-korean-caps-font
  '( :family "KoPubBatang"
     :weight medium
     :slant normal
     :bold ( :weight bold)
     :bold-italic ( :weight bold))
  "Korean caps font specification, or nil to leave it alone."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-korean-caps-fallbacks
  '("MaruBuri")
  "Korean caps fallbacks tried after the primary setting.
This list is inactive when `mbtype-korean-caps-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-symbols-font nil
  "Symbols font specification, or nil to keep native selection.
Applies to the `symbol' script without modifying private-use icon
ranges or Emoji."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-symbols-fallbacks nil
  "Symbol fallbacks tried after `mbtype-symbols-font'.
This list is inactive when `mbtype-symbols-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-emoji-font nil
  "Emoji font specification, or nil to keep native selection.
Applies to the `emoji' script."
  :type mbtype--font-spec-type
  :group 'mbtype)

(defcustom mbtype-emoji-fallbacks nil
  "Emoji fallbacks tried after `mbtype-emoji-font'.
This list is inactive when `mbtype-emoji-font' is nil."
  :type mbtype--fallback-list-type
  :group 'mbtype)

(defcustom mbtype-character-overrides nil
  "Alist of explicit character, range, or script font overrides.
Each entry is (TARGET . SPEC) where TARGET is a character, a
\(FROM . TO) character range, or a script symbol, and SPEC is a
font specification or ordered list of font specifications.  Overrides
apply after category CJK, Symbols, and Emoji mappings."
  :type '(alist :key-type (choice character
                                  (cons character character)
                                  symbol)
                :value-type (choice string
                                    (plist :tag "Font specification")
                                    (repeat (choice string plist))))
  :group 'mbtype)

(defcustom mbtype-han-font-priority '(chinese japanese korean)
  "Ordered language priority for shared Han and CJK punctuation.
Each element must be a distinct symbol from `chinese', `japanese',
and `korean'.  The leftmost language is preferred.  Nil leaves
shared Han and punctuation to Emacs's native font selection while
keeping language-specific scripts on their configured fonts."
  :type '(repeat (choice (const :tag "Chinese" chinese)
                         (const :tag "Japanese" japanese)
                         (const :tag "Korean" korean)))
  :group 'mbtype)

(defcustom mbtype-ui-face-alist
  '((variable-pitch . serif)
    (header-line . monospace)
    (tab-line . monospace)
    (tab-bar . monospace)
    (mode-line . caps)
    (mode-line-active . caps)
    (mode-line-inactive . caps)
    (mode-line-buffer-id . caps)
    (mode-line-emphasis . caps)
    (minibuffer-prompt . caps)
    (completions-group-title . caps)
    (outline-1 . sans)
    (outline-2 . sans)
    (outline-3 . sans)
    (outline-4 . sans)
    (outline-5 . sans)
    (outline-6 . sans)
    (outline-7 . sans)
    (outline-8 . sans)
    (info-title-1 . sans)
    (info-title-2 . sans)
    (info-title-3 . sans)
    (info-title-4 . sans)
    (info-menu-header . sans)
    (shr-h1 . sans)
    (shr-h2 . sans)
    (shr-h3 . sans)
    (shr-h4 . sans)
    (shr-h5 . sans)
    (shr-h6 . sans)
    (shortdoc-heading . sans)
    (custom-group-tag . sans)
    (custom-group-tag-1 . sans))
  "Alist mapping UI and heading faces to MBType categories.
Each entry is (FACE . CATEGORY), where CATEGORY is `monospace',
`sans', `serif', or `caps'.  Set to nil to leave UI faces untouched.
Built-in faces loaded after `mbtype-mode' is enabled are applied
automatically when their defining libraries load."
  :type '(alist :key-type (symbol :tag "Face")
                :value-type (choice (const :tag "Monospace" monospace)
                                    (const :tag "Sans" sans)
                                    (const :tag "Serif" serif)
                                    (const :tag "Caps" caps)))
  :group 'mbtype)

(defcustom mbtype-prose-height nil
  "Optional relative height factor for `mbtype-prose-mode' buffers.
When nil, preserve the frame's text size.  When set to a positive
number such as 1.1, scale prose text and inline `fixed-pitch' text
together."
  :type '(choice (const :tag "Preserve frame size" nil)
                 (number :tag "Relative height factor"))
  :group 'mbtype)

(defcustom mbtype-frame-predicate #'identity
  "Function accepting a graphical frame to manage.
Non-nil means manage that frame.  Terminal frames are always skipped.
Change this option and call `mbtype-refresh' to update the scope."
  :type 'function
  :group 'mbtype)

(defcustom mbtype-after-refresh-hook nil
  "Hook run after MBType refreshes managed frames and prose buffers.
Optional extensions such as `mbtype-org' can use this hook to
reconcile buffer-local face mappings after theme or option changes."
  :type 'hook
  :group 'mbtype)

;;; Category faces

(defface mbtype-monospace-face '((t))
  "Face for regular Monospace category text."
  :group 'mbtype)

(defface mbtype-monospace-bold-face '((t))
  "Face for bold Monospace category text."
  :group 'mbtype)

(defface mbtype-monospace-italic-face '((t))
  "Face for italic Monospace category text."
  :group 'mbtype)

(defface mbtype-monospace-bold-italic-face '((t))
  "Face for bold-italic Monospace category text."
  :group 'mbtype)

(defface mbtype-sans-face '((t))
  "Face for regular Sans category text."
  :group 'mbtype)

(defface mbtype-sans-bold-face '((t))
  "Face for bold Sans category text."
  :group 'mbtype)

(defface mbtype-sans-italic-face '((t))
  "Face for italic Sans category text."
  :group 'mbtype)

(defface mbtype-sans-bold-italic-face '((t))
  "Face for bold-italic Sans category text."
  :group 'mbtype)

(defface mbtype-serif-face '((t))
  "Face for regular Serif category text."
  :group 'mbtype)

(defface mbtype-serif-bold-face '((t))
  "Face for bold Serif category text."
  :group 'mbtype)

(defface mbtype-serif-italic-face '((t))
  "Face for italic Serif category text."
  :group 'mbtype)

(defface mbtype-serif-bold-italic-face '((t))
  "Face for bold-italic Serif category text."
  :group 'mbtype)

(defface mbtype-caps-face '((t))
  "Face for regular Caps category text."
  :group 'mbtype)

(defface mbtype-caps-bold-face '((t))
  "Face for bold Caps category text."
  :group 'mbtype)

(defface mbtype-caps-italic-face '((t))
  "Face for italic Caps category text."
  :group 'mbtype)

(defface mbtype-caps-bold-italic-face '((t))
  "Face for bold-italic Caps category text."
  :group 'mbtype)

(defface mbtype--baseline-bold-face '((t))
  "Internal remapping face for baseline bold typography."
  :group 'mbtype)

(defface mbtype--baseline-italic-face '((t))
  "Internal remapping face for baseline italic typography."
  :group 'mbtype)

(defface mbtype--baseline-bold-italic-face '((t))
  "Internal remapping face for baseline bold-italic typography."
  :group 'mbtype)

(defvar mbtype--faces '(default fixed-pitch)
  "Faces whose font families and fontsets MBType manages.")

(defvar mbtype--categories '(monospace sans serif caps)
  "Supported text font category symbols.")

(defvar mbtype--styles '(regular bold italic bold-italic)
  "Supported font style symbols within each category.")

(defvar mbtype--style-keywords
  '((regular . :regular)
    (bold . :bold)
    (italic . :italic)
    (bold-italic . :bold-italic))
  "Mapping from style symbols to specification plist keys.")

(defvar mbtype--spec-keys
  '(:family :weight :slant :width :foundry :scale :fallbacks)
  "Allowed keys in a single-style font specification plist.")

(defvar mbtype--role-spec-keys
  (append mbtype--spec-keys '(:regular :bold :italic :bold-italic))
  "Allowed keys in a role font specification plist.")

(defvar mbtype--category-faces
  '(((monospace . regular) . mbtype-monospace-face)
    ((monospace . bold) . mbtype-monospace-bold-face)
    ((monospace . italic) . mbtype-monospace-italic-face)
    ((monospace . bold-italic) . mbtype-monospace-bold-italic-face)
    ((sans . regular) . mbtype-sans-face)
    ((sans . bold) . mbtype-sans-bold-face)
    ((sans . italic) . mbtype-sans-italic-face)
    ((sans . bold-italic) . mbtype-sans-bold-italic-face)
    ((serif . regular) . mbtype-serif-face)
    ((serif . bold) . mbtype-serif-bold-face)
    ((serif . italic) . mbtype-serif-italic-face)
    ((serif . bold-italic) . mbtype-serif-bold-italic-face)
    ((caps . regular) . mbtype-caps-face)
    ((caps . bold) . mbtype-caps-bold-face)
    ((caps . italic) . mbtype-caps-italic-face)
    ((caps . bold-italic) . mbtype-caps-bold-italic-face))
  "Alist mapping (CATEGORY . STYLE) to owned MBType face symbols.")

(defvar mbtype--baseline-style-faces
  '((bold . mbtype--baseline-bold-face)
    (italic . mbtype--baseline-italic-face)
    (bold-italic . mbtype--baseline-bold-italic-face))
  "Internal faces remapping built-in emphasis faces on frames.")

(defvar mbtype--cjk-languages '(chinese japanese korean)
  "Supported CJK language symbols.")

(defvar mbtype--language-scripts
  '((chinese . bopomofo)
    (japanese . kana)
    (korean . hangul))
  "Language-specific scripts managed independently of Han priority.")

(defvar mbtype--shared-punctuation-ranges
  '((#x3000 . #x303f) (#xff01 . #xff60) (#xffe0 . #xffe6))
  "East Asian punctuation and fullwidth ranges following Han order.")

(defvar mbtype--ui-attributes
  '(:inherit :family :weight :slant :width :foundry)
  "Face attributes MBType may manage on mapped UI and heading faces.")

(defvar mbtype--bold-weights
  '(semi-bold semibold demi-bold demibold bold
              extra-bold extrabold ultra-bold ultrabold black heavy)
  "Face weights treated as bold when matching category styles.")

(defvar mbtype--italic-slants
  '(italic oblique reverse-italic reverse-oblique)
  "Face slants treated as italic when matching category styles.")

(cl-defstruct (mbtype--slot (:constructor mbtype--make-slot))
  face attribute baseline applied status)

(cl-defstruct (mbtype--state (:constructor mbtype--make-state))
  slots ui-slots issues fontsets rescales)

(defvar-local mbtype--prose-cookies nil
  "Face-remapping cookies owned by `mbtype-prose-mode'.")

(defvar mbtype-prose-mode)

(defvar mbtype--frames (make-hash-table :test #'eq)
  "Managed frames and their restoration records.")

(defvar mbtype--fontsets (make-hash-table :test #'equal)
  "Reusable fontsets indexed by their complete specifications.")

(defvar mbtype--fontset-number 0
  "Counter for owned fontset names.")

(defvar mbtype--rescale-entries nil
  "Owned cons cells installed in `face-font-rescale-alist'.")

(defvar mbtype--remapping-installed nil
  "Non-nil while MBType owns global baseline style remappings.")

(defvar mbtype--theme-changing nil
  "Non-nil while a theme operation has suspended typography.")

(defvar mbtype-mode)

(defvar mbtype--rescale-specs nil
  "Last applied rescale specification alist owned by MBType.")

(defun mbtype--nonempty-string-p (value)
  "Return non-nil if VALUE is a nonempty string."
  (and (stringp value) (> (length value) 0)))

(defun mbtype--plist-p (value)
  "Return non-nil if VALUE is a proper keyword property list."
  (and (proper-list-p value)
       (cl-evenp (length value))
       (let ((cursor value)
             (ok t))
         (while (and ok cursor)
           (unless (keywordp (car cursor))
             (setq ok nil))
           (setq cursor (cddr cursor)))
         ok)))

(defun mbtype--valid-spec-p (value &optional allow-fallbacks)
  "Return non-nil if VALUE is a valid single-style font spec.
When ALLOW-FALLBACKS is non-nil, allow a `:fallbacks' key."
  (cond
   ((mbtype--nonempty-string-p value) t)
   ((and value (mbtype--plist-p value))
    (let ((cursor value)
          (ok t))
      (while (and ok cursor)
        (let ((key (car cursor))
              (val (cadr cursor)))
          (cond
           ((eq key :family)
            (setq ok (mbtype--nonempty-string-p val)))
           ((memq key '(:weight :slant :width))
            (setq ok (and (symbolp val) (not (booleanp val)))))
           ((eq key :foundry)
            (setq ok (mbtype--nonempty-string-p val)))
           ((eq key :scale)
            (setq ok (and (numberp val) (> val 0))))
           ((and allow-fallbacks (eq key :fallbacks))
            (setq ok (and (proper-list-p val)
                          (cl-every #'mbtype--valid-spec-p val))))
           (t (setq ok nil))))
        (setq cursor (cddr cursor)))
      ok))))

(defun mbtype--valid-role-spec-p (value)
  "Return non-nil if VALUE is a valid role font specification."
  (cond
   ((null value) t)
   ((mbtype--nonempty-string-p value) t)
   ((and value (mbtype--plist-p value))
    (let ((cursor value)
          (ok t)
          (has-family (mbtype--nonempty-string-p
                       (plist-get value :family))))
      (while (and ok cursor)
        (let ((key (car cursor))
              (val (cadr cursor)))
          (cond
           ((eq key :family)
            (setq ok (mbtype--nonempty-string-p val)))
           ((memq key '(:weight :slant :width))
            (setq ok (and (symbolp val) (not (booleanp val)))))
           ((eq key :foundry)
            (setq ok (mbtype--nonempty-string-p val)))
           ((eq key :scale)
            (setq ok (and (numberp val) (> val 0))))
           ((eq key :fallbacks)
            (setq ok (and (proper-list-p val)
                          (cl-every #'mbtype--valid-spec-p val))))
           ((memq key '(:regular :bold :italic :bold-italic))
            (setq ok (mbtype--valid-spec-p val t))
            (when (or (mbtype--nonempty-string-p val)
                      (and (listp val)
                           (mbtype--nonempty-string-p
                            (plist-get val :family))))
              (setq has-family t)))
           (t (setq ok nil))))
        (setq cursor (cddr cursor)))
      (and ok has-family)))))

(defun mbtype--valid-override-target-p (target)
  "Return non-nil if TARGET is a valid character override target."
  (or (characterp target)
      (and (symbolp target) (not (booleanp target)))
      (and (consp target)
           (characterp (car target))
           (characterp (cdr target))
           (<= (car target) (cdr target)))))

(defun mbtype--override-specs (value)
  "Normalize override VALUE to a list of specs, or nil if invalid."
  (cond
   ((mbtype--valid-spec-p value) (list value))
   ((and value (proper-list-p value)
         (not (keywordp (car value)))
         (cl-every #'mbtype--valid-spec-p value))
    value)))

(defun mbtype--category-label (category)
  "Return the display label for CATEGORY."
  (pcase category
    ('monospace "Monospace")
    ('sans "Sans")
    ('serif "Serif")
    ('caps "Caps")))

(defun mbtype--language-label (language)
  "Return the display label for CJK LANGUAGE."
  (pcase language
    ('chinese "Chinese")
    ('japanese "Japanese")
    ('korean "Korean")))

(defun mbtype--latin-option (category)
  "Return the configured Latin font spec for CATEGORY."
  (pcase category
    ('monospace mbtype-monospace-font)
    ('sans mbtype-sans-font)
    ('serif mbtype-serif-font)
    ('caps mbtype-caps-font)))

(defun mbtype--language-options (category language)
  "Return (PRIMARY . FALLBACKS) configured for CATEGORY and LANGUAGE."
  (pcase (cons category language)
    ('(monospace . chinese)
     (cons mbtype-chinese-monospace-font
           mbtype-chinese-monospace-fallbacks))
    ('(monospace . japanese)
     (cons mbtype-japanese-monospace-font
           mbtype-japanese-monospace-fallbacks))
    ('(monospace . korean)
     (cons mbtype-korean-monospace-font
           mbtype-korean-monospace-fallbacks))
    ('(sans . chinese)
     (cons mbtype-chinese-sans-font
           mbtype-chinese-sans-fallbacks))
    ('(sans . japanese)
     (cons mbtype-japanese-sans-font
           mbtype-japanese-sans-fallbacks))
    ('(sans . korean)
     (cons mbtype-korean-sans-font
           mbtype-korean-sans-fallbacks))
    ('(serif . chinese)
     (cons mbtype-chinese-serif-font
           mbtype-chinese-serif-fallbacks))
    ('(serif . japanese)
     (cons mbtype-japanese-serif-font
           mbtype-japanese-serif-fallbacks))
    ('(serif . korean)
     (cons mbtype-korean-serif-font
           mbtype-korean-serif-fallbacks))
    ('(caps . chinese)
     (cons mbtype-chinese-caps-font
           mbtype-chinese-caps-fallbacks))
    ('(caps . japanese)
     (cons mbtype-japanese-caps-font
           mbtype-japanese-caps-fallbacks))
    ('(caps . korean)
     (cons mbtype-korean-caps-font
           mbtype-korean-caps-fallbacks))))

(defun mbtype--normalize-spec (spec)
  "Normalize single-style SPEC into a clean property list."
  (cond
   ((mbtype--nonempty-string-p spec) (list :family spec))
   ((and spec (mbtype--plist-p spec))
    (let (result)
      (dolist (key '(:family :weight :slant :width :foundry :scale))
        (when-let* ((value (plist-get spec key)))
          (setq result (plist-put result key value))))
      result))))

(defun mbtype--style-spec (role-spec style)
  "Extract the normalized single-style spec for STYLE from ROLE-SPEC."
  (cond
   ((null role-spec) nil)
   ((mbtype--nonempty-string-p role-spec)
    (list :family role-spec))
   ((mbtype--plist-p role-spec)
    (let* ((base (mbtype--normalize-spec role-spec))
           (base-family (plist-get base :family))
           (override (plist-get role-spec
                                (alist-get style
                                           mbtype--style-keywords)))
           (norm-override (mbtype--normalize-spec override))
           (over-family (plist-get norm-override :family))
           (merged
            (cond
             ((null norm-override) base)
             ((or (null over-family)
                  (equal over-family base-family))
              (let ((copy (copy-sequence base)))
                (dolist (key '(:family :weight :slant :width
                                       :foundry :scale))
                  (when-let* ((val (plist-get norm-override key)))
                    (setq copy (plist-put copy key val))))
                copy))
             (t norm-override))))
      (when (mbtype--nonempty-string-p (plist-get merged :family))
        merged)))))

(defun mbtype--style-fallbacks (role-spec style)
  "Return inline `:fallbacks' from ROLE-SPEC for STYLE."
  (when (and role-spec (mbtype--plist-p role-spec))
    (let* ((override (plist-get role-spec
                                (alist-get style
                                           mbtype--style-keywords)))
           (override-fb (and (listp override)
                             (mbtype--plist-p override)
                             (plist-member override :fallbacks))))
      (if override-fb
          (cadr override-fb)
        (plist-get role-spec :fallbacks)))))

(defun mbtype--role-candidates (role-spec fallbacks style)
  "Return ordered normalized candidate specs for ROLE-SPEC and STYLE.
FALLBACKS is the external fallback list for the role.  Nil ROLE-SPEC
disables the role and all fallbacks."
  (when role-spec
    (let ((primary (mbtype--style-spec role-spec style))
          (extra (append (mbtype--style-fallbacks role-spec style)
                         (and (proper-list-p fallbacks) fallbacks)))
          candidates)
      (when primary
        (push primary candidates))
      (dolist (item extra)
        (when-let* ((norm (mbtype--normalize-spec item)))
          (when (plist-get norm :family)
            (push norm candidates))))
      (delete-dups (nreverse candidates)))))

(defun mbtype--validate-options ()
  "Check configuration before changing any faces."
  (dolist (category mbtype--categories)
    (let ((latin (mbtype--latin-option category)))
      (unless (mbtype--valid-role-spec-p latin)
        (user-error "Invalid %s font specification"
                    (mbtype--category-label category))))
    (dolist (language mbtype--cjk-languages)
      (let* ((options (mbtype--language-options category language))
             (primary (car options))
             (fallbacks (cdr options)))
        (unless (mbtype--valid-role-spec-p primary)
          (user-error "Invalid %s %s font specification"
                      (mbtype--language-label language)
                      (mbtype--category-label category)))
        (unless (and (proper-list-p fallbacks)
                     (cl-every #'mbtype--valid-spec-p fallbacks))
          (user-error "Invalid %s %s fallbacks"
                      (mbtype--language-label language)
                      (mbtype--category-label category))))))
  (dolist (entry (list (list "Symbols" mbtype-symbols-font
                             mbtype-symbols-fallbacks)
                       (list "Emoji" mbtype-emoji-font
                             mbtype-emoji-fallbacks)))
    (unless (mbtype--valid-role-spec-p (nth 1 entry))
      (user-error "Invalid %s font specification" (nth 0 entry)))
    (unless (and (proper-list-p (nth 2 entry))
                 (cl-every #'mbtype--valid-spec-p (nth 2 entry)))
      (user-error "Invalid %s fallbacks" (nth 0 entry))))
  (unless (and (proper-list-p mbtype-character-overrides)
               (cl-every (lambda (entry)
                           (and (consp entry)
                                (mbtype--valid-override-target-p
                                 (car entry))
                                (mbtype--override-specs (cdr entry))))
                         mbtype-character-overrides))
    (user-error "Invalid character override specification"))
  (unless (and (proper-list-p mbtype-han-font-priority)
               (cl-every (lambda (language)
                           (memq language mbtype--cjk-languages))
                         mbtype-han-font-priority)
               (= (length mbtype-han-font-priority)
                  (length (cl-remove-duplicates
                           mbtype-han-font-priority :test #'eq))))
    (user-error
     "Han font priority must list distinct CJK languages"))
  (unless (and (proper-list-p mbtype-ui-face-alist)
               (cl-every (lambda (entry)
                           (and (consp entry)
                                (symbolp (car entry))
                                (not (booleanp (car entry)))
                                (memq (cdr entry)
                                      mbtype--categories)))
                         mbtype-ui-face-alist))
    (user-error "Invalid UI face category mapping"))
  (unless (or (null mbtype-prose-height)
              (and (numberp mbtype-prose-height)
                   (> mbtype-prose-height 0)))
    (user-error "Prose height must be nil or a positive number"))
  (unless (functionp mbtype-frame-predicate)
    (user-error "Frame predicate must be a function")))

;;;###autoload
(defun mbtype-category-face (category &optional style)
  "Return the MBType face for CATEGORY and STYLE.
CATEGORY is one of `monospace', `sans', `serif', or `caps'.
STYLE defaults to `regular' and may also be `bold', `italic', or
`bold-italic'."
  (let* ((style (or style 'regular))
         (face (alist-get (cons category style)
                          mbtype--category-faces nil nil #'equal)))
    (unless face
      (user-error "Unknown MBType category/style: %S %S"
                  category style))
    face))

;;;###autoload
(defun mbtype-category-fontset (category &optional style frame)
  "Return the active MBType fontset for CATEGORY and STYLE on FRAME.
STYLE defaults to `regular'; FRAME defaults to the selected frame.
Return nil if FRAME is unmanaged or has no owned fontset for the
requested category and style."
  (let* ((style (or style 'regular))
         (frame (or frame (selected-frame))))
    (mbtype-category-face category style)
    (when-let* ((state (gethash frame mbtype--frames)))
      (alist-get (cons category style)
                 (mbtype--state-fontsets state) nil nil #'equal))))

(defun mbtype--eligible-p (frame)
  "Return non-nil if FRAME is eligible for typography."
  (and (frame-live-p frame)
       (display-graphic-p frame)
       (funcall mbtype-frame-predicate frame)))

(defun mbtype--read (frame slot)
  "Read the raw attribute for SLOT on FRAME."
  (face-attribute (mbtype--slot-face slot)
                  (mbtype--slot-attribute slot) frame nil))

(defun mbtype--set-fontset (face frame name)
  "Bind NAME to FACE on FRAME without replacing its ASCII font."
  (if (not (eq face 'default))
      (set-face-attribute face frame :fontset name)
    ;; Redisplay overwrites default's :fontset from the frame.  The
    ;; native font parameter accepts (FONTSET . FONT-OBJECT), also
    ;; used by set-fontset-font when changing an ASCII mapping.
    (let ((font (face-attribute 'default :font frame))
          (parameter (frame-parameter frame 'font-parameter)))
      (unless (fontp font 'font-object)
        (error "The frame's ASCII font has not been realized"))
      (modify-frame-parameters
       frame (list (cons 'font (cons name font))
                   (cons 'font-parameter parameter))))))

(defun mbtype--state (frame)
  "Return the restoration state for FRAME, creating it if needed."
  (or (gethash frame mbtype--frames)
      (let (slots)
        (dolist (face mbtype--faces)
          (dolist (attribute '(:family :fontset))
            (push (mbtype--make-slot
                   :face face
                   :attribute attribute) slots)))
        (puthash frame (mbtype--make-state :slots (nreverse slots))
                 mbtype--frames))))

(defun mbtype--slot (state face attribute)
  "Find FACE's ATTRIBUTE record in STATE."
  (cl-find-if (lambda (slot)
                (and (eq face (mbtype--slot-face slot))
                     (eq attribute (mbtype--slot-attribute slot))))
              (mbtype--state-slots state)))

(defun mbtype--ui-slot (state face attribute)
  "Find UI FACE's ATTRIBUTE record in STATE."
  (cl-find-if (lambda (slot)
                (and (eq face (mbtype--slot-face slot))
                     (eq attribute (mbtype--slot-attribute slot))))
              (mbtype--state-ui-slots state)))

(defun mbtype--ensure-ui-slots (state face)
  "Ensure STATE tracks UI attributes for defined FACE."
  (when (facep face)
    (let ((slots (mbtype--state-ui-slots state)))
      (dolist (attribute mbtype--ui-attributes)
        (unless (mbtype--ui-slot state face attribute)
          (push (mbtype--make-slot
                 :face face
                 :attribute attribute)
                slots)))
      (setf (mbtype--state-ui-slots state) slots))))

(defun mbtype--notice (state format-string &rest arguments)
  "Record FORMAT-STRING with ARGUMENTS in STATE."
  (cl-pushnew (apply #'format format-string arguments)
              (mbtype--state-issues state) :test #'equal))

(defun mbtype--check-slot-list (frame state slots)
  "Capture baselines and release externally changed SLOTS on FRAME.
Record released slot notices in STATE."
  (dolist (slot slots)
    (when (facep (mbtype--slot-face slot))
      (let ((value (mbtype--read frame slot)))
        (cond
         ((null (mbtype--slot-status slot))
          (setf (mbtype--slot-baseline slot) value))
         ((and (eq (mbtype--slot-status slot) 'owned)
               (not (equal value (mbtype--slot-applied slot))))
          (setf (mbtype--slot-status slot) 'released))))
      (when (eq (mbtype--slot-status slot) 'released)
        (mbtype--notice state "%s %s: changed outside MBType"
                        (mbtype--slot-face slot)
                        (mbtype--slot-attribute slot))))))

(defun mbtype--check-ownership (frame state)
  "Capture baselines and release externally changed slots on FRAME.
Update STATE before writing any attributes."
  (mbtype--check-slot-list frame state (mbtype--state-slots state))
  (mbtype--check-slot-list frame state
                           (mbtype--state-ui-slots state)))

(defun mbtype--set (frame slot value)
  "Set SLOT on FRAME to VALUE if it differs."
  (unless (equal value (mbtype--read frame slot))
    (if (eq (mbtype--slot-attribute slot) :fontset)
        (mbtype--set-fontset (mbtype--slot-face slot) frame value)
      (set-face-attribute (mbtype--slot-face slot) frame
                          (mbtype--slot-attribute slot) value))))

(defun mbtype--write (frame slot value)
  "Write VALUE on FRAME using SLOT's captured baseline."
  (setf (mbtype--slot-status slot) 'owned)
  (unwind-protect
      (mbtype--set frame slot value)
    (setf (mbtype--slot-applied slot) (mbtype--read frame slot))))

(defun mbtype--update-face (frame state face family fontset)
  "Apply FAMILY and FONTSET to FACE on FRAME using STATE.
Nil values restore owned attributes.  Preserve external edits."
  (let* ((latin (mbtype--slot state face :family))
         (cjk (mbtype--slot state face :fontset))
         (binding (if (eq (mbtype--slot-status cjk) 'released)
                      (mbtype--read frame cjk)
                    (mbtype--slot-baseline cjk)))
         ready)
    (unwind-protect
        (progn
          (unless (eq (mbtype--slot-status latin) 'released)
            (cond
             (family (mbtype--write frame latin family))
             ((eq (mbtype--slot-status latin) 'owned)
              (mbtype--set frame latin (mbtype--slot-baseline latin))
              (setf (mbtype--slot-status latin) nil))))
          (setq ready t))
      ;; A family write can replace the frame fontset, even if it
      ;; signals.  Restore the binding before an outer rollback.
      (if (and ready fontset
               (not (eq (mbtype--slot-status cjk) 'released)))
          (mbtype--write frame cjk fontset)
        (mbtype--set frame cjk binding)
        (when (eq (mbtype--slot-status cjk) 'owned)
          (setf (mbtype--slot-status cjk) nil))))))

(defun mbtype--reset-owned-faces (frame state)
  "Reset MBType-owned category and baseline style faces on FRAME."
  (let* ((default-slot (mbtype--slot state 'default :fontset))
         (baseline (and default-slot
                        (mbtype--slot-baseline default-slot))))
    (dolist (face (append (mapcar #'cdr mbtype--category-faces)
                          (mapcar #'cdr
                                  mbtype--baseline-style-faces)))
      (set-face-attribute face frame
                          :family 'unspecified
                          :weight 'unspecified
                          :slant 'unspecified
                          :width 'unspecified
                          :foundry 'unspecified)
      (when (and (stringp baseline)
                 (stringp (face-attribute face :fontset frame nil)))
        (set-face-attribute face frame :fontset baseline)))
    (setf (mbtype--state-fontsets state) nil
          (mbtype--state-rescales state) nil)))

(defun mbtype--restore-ui-face (frame state face)
  "Restore still-owned UI attributes for FACE in STATE on FRAME."
  (when (facep face)
    (dolist (attribute mbtype--ui-attributes)
      (when-let* ((slot (mbtype--ui-slot state face attribute)))
        (when (eq (mbtype--slot-status slot) 'owned)
          (mbtype--set frame slot (mbtype--slot-baseline slot))
          (setf (mbtype--slot-status slot) nil))))))

(defun mbtype--restore-ui-faces (frame state)
  "Restore all still-owned UI face attributes in STATE on FRAME."
  (let (faces)
    (dolist (slot (mbtype--state-ui-slots state))
      (cl-pushnew (mbtype--slot-face slot) faces :test #'eq))
    (dolist (face faces)
      (mbtype--restore-ui-face frame state face))))

(defun mbtype--restore (frame state)
  "Restore still-owned values in STATE on FRAME."
  (when (frame-live-p frame)
    (mbtype--check-ownership frame state)
    (mbtype--restore-ui-faces frame state)
    (dolist (face mbtype--faces)
      (mbtype--update-face frame state face nil nil))
    (mbtype--reset-owned-faces frame state)))

(defun mbtype--font-spec-from-plist (plist)
  "Create an Emacs font-spec from normalized PLIST."
  (let ((spec (font-spec :family (plist-get plist :family))))
    (dolist (attribute '(:weight :slant :width :foundry))
      (when-let* ((value (plist-get plist attribute)))
        (font-put spec attribute value)))
    spec))

(defun mbtype--fontset-plist (plist)
  "Return the fontset-relevant subset of normalized PLIST."
  (let (result)
    (dolist (key '(:family :weight :slant :width :foundry))
      (when-let* ((value (plist-get plist key)))
        (setq result (plist-put result key value))))
    result))

(defun mbtype--resolve-spec (plist frame &optional face)
  "Resolve normalized font PLIST on FRAME, respecting FACE if given.
Return a resolved plist with `:spec', `:entity', and `:scale', or
nil if no installed font matches.  Keep family aliases in `:spec'."
  (when-let* ((family (and plist (plist-get plist :family))))
    (let ((spec (font-spec :family family)))
      (dolist (attribute '(:weight :slant :width :foundry))
        (let ((value (or (plist-get plist attribute)
                         (and face
                              (face-attribute face attribute frame
                                              'default)))))
          (when (and value (not (eq value 'unspecified)))
            (font-put spec attribute value))))
      (when-let* ((entity (car (list-fonts spec frame 1))))
        (list :spec (mbtype--fontset-plist plist)
              :entity entity
              :scale (plist-get plist :scale))))))

(defun mbtype--rescale-entry (resolved)
  "Return a rescale (KEY-PLIST . SCALE) from RESOLVED, or nil."
  (when-let* ((scale (plist-get resolved :scale))
              (entity (plist-get resolved :entity))
              (spec (plist-get resolved :spec))
              (canonical (font-get entity :family)))
    (let* ((canonical-name (symbol-name canonical))
           (requested (plist-get spec :family))
           (key (list :family canonical-name)))
      (when (or (plist-get spec :weight)
                (not (string-equal-ignore-case
                      canonical-name requested)))
        (when-let* ((weight (font-get entity :weight)))
          (setq key (plist-put key :weight weight))))
      (when (plist-get spec :slant)
        (when-let* ((slant (font-get entity :slant)))
          (setq key (plist-put key :slant slant))))
      (cons key scale))))

(defun mbtype--sync-rescales ()
  "Reconcile owned `face-font-rescale-alist' entries across frames."
  (let (desired)
    (maphash
     (lambda (_frame state)
       (dolist (entry (mbtype--state-rescales state))
         (unless (assoc (car entry) desired)
           (push entry desired))))
     mbtype--frames)
    (setq desired (nreverse desired))
    (unless (equal desired mbtype--rescale-specs)
      (when mbtype--rescale-entries
        (setq face-font-rescale-alist
              (cl-remove-if (lambda (cell)
                              (memq cell mbtype--rescale-entries))
                            face-font-rescale-alist))
        (setq mbtype--rescale-entries nil))
      (dolist (entry (reverse desired))
        (let ((cell (cons (mbtype--font-spec-from-plist (car entry))
                          (cdr entry))))
          (push cell mbtype--rescale-entries)
          (push cell face-font-rescale-alist)))
      (setq mbtype--rescale-specs desired)
      (clear-face-cache))))

(defun mbtype--strip-remappings (alist)
  "Return ALIST without MBType-owned baseline remapping faces."
  (let ((owned (mapcar #'cdr mbtype--baseline-style-faces))
        result)
    (dolist (entry alist)
      (let* ((face (car entry))
             (specs (cdr entry))
             (filtered
              (if (listp specs)
                  (cl-remove-if (lambda (item) (memq item owned))
                                specs)
                specs)))
        (cond
         ((equal filtered specs) (push entry result))
         ((equal filtered (list face)) nil)
         (filtered (push (cons face filtered) result)))))
    (nreverse result)))

(defun mbtype--install-remappings ()
  "Install global baseline style remappings without duplicating."
  (let ((alist (mbtype--strip-remappings
                (default-value 'face-remapping-alist))))
    (dolist (entry (reverse mbtype--baseline-style-faces))
      (let* ((target (car entry))
             (own (cdr entry))
             (existing (assq target alist)))
        (if existing
            (setcdr existing
                    (append (if (listp (cdr existing))
                                (copy-sequence (cdr existing))
                              (list (cdr existing)))
                            (list own)))
          (push (list target target own) alist))))
    (setq-default face-remapping-alist alist)
    (setq mbtype--remapping-installed t)))

(defun mbtype--remove-remappings ()
  "Remove MBType-owned global and inherited baseline remappings."
  (setq-default face-remapping-alist
                (mbtype--strip-remappings
                 (default-value 'face-remapping-alist)))
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (local-variable-p 'face-remapping-alist)
        (setq face-remapping-alist
              (mbtype--strip-remappings face-remapping-alist)))))
  (setq mbtype--remapping-installed nil))

(defun mbtype--native-fontset (name frame)
  "Describe an ordinary automatic fontset NAME on FRAME.
Return (t REGISTRY) for an automatic fontset, (t nil) for the
global default, and nil for unsupported custom fontsets.
Only automatic fontsets containing unrestricted registry specs are
supported.  The query API cannot export arbitrary specs losslessly."
  (let ((name (query-fontset name)))
    (cond
     ((equal name (query-fontset "fontset-default")) '(t nil))
     ((and name
           (string-match-p
            "fontset-\\(?:startup\\|auto[0-9]+\\)\\'" name))
      (let* ((info (fontset-info name frame))
             (fallback (char-table-range info nil))
             (pattern (caar fallback))
             (registry (and (stringp pattern)
                            (font-get (font-spec :name pattern)
                                      :registry)))
             (expected (and registry
                            (font-xlfd-name
                             (font-spec :registry registry))))
             (valid (and expected (equal pattern expected)
                         (= (length fallback) 1))))
        (map-char-table
         (lambda (_range value)
           (unless (and (= (length value) 1)
                        (equal (caar value) expected))
             (setq valid nil)))
         info)
        (and valid (list t registry)))))))

(defun mbtype--language-script-p (script)
  "Return non-nil if SCRIPT belongs to one CJK language."
  (rassq script mbtype--language-scripts))

(defun mbtype--shared-punctuation-p (character)
  "Return non-nil if CHARACTER follows Han punctuation priority."
  (and (not (mbtype--language-script-p
             (aref char-script-table character)))
       (cl-some (lambda (bounds)
                  (<= (car bounds) character (cdr bounds)))
                mbtype--shared-punctuation-ranges)))

(defun mbtype--shared-ranges ()
  "Return shared Han and East Asian punctuation fontset targets.
Exclude characters belonging to language-specific CJK scripts."
  (let ((ranges '(han)))
    (dolist (bounds mbtype--shared-punctuation-ranges)
      (let ((start nil)
            (char (car bounds))
            (end (cdr bounds)))
        (while (<= char end)
          (if (mbtype--language-script-p
               (aref char-script-table char))
              (when start
                (push (cons start (1- char)) ranges)
                (setq start nil))
            (unless start
              (setq start char)))
          (setq char (1+ char)))
        (when start
          (push (cons start end) ranges))))
    (nreverse ranges)))

(defun mbtype--resolve-list (candidates frame label &optional state)
  "Resolve normalized CANDIDATES on FRAME.
Return a plist (:specs SPEC-LIST :rescales RESCALE-LIST).
When STATE is non-nil, record unavailable families with LABEL."
  (let (specs rescales)
    (dolist (candidate candidates)
      (if-let* ((resolved (mbtype--resolve-spec candidate frame)))
          (progn
            (push (plist-get resolved :spec) specs)
            (when-let* ((scale (mbtype--rescale-entry resolved)))
              (push scale rescales)))
        (when state
          (mbtype--notice state "Unavailable %s font: %s"
                          label (plist-get candidate :family)))))
    (list :specs (nreverse specs)
          :rescales (nreverse rescales))))

(defun mbtype--resolve-category (frame category style &optional state)
  "Resolve CJK, Symbols, Emoji, and override mappings for FRAME.
CATEGORY and STYLE select the role and style.  When STATE is
non-nil, record unavailable notices there."
  (let (resolved shared rescales mappings)
    (dolist (language mbtype--cjk-languages)
      (let* ((options (mbtype--language-options category language))
             (candidates (mbtype--role-candidates
                          (car options) (cdr options) style))
             (result (mbtype--resolve-list
                      candidates frame
                      (mbtype--language-label language) state)))
        (setq rescales (append rescales
                               (plist-get result :rescales)))
        (push (cons language (plist-get result :specs)) resolved)))
    (when (proper-list-p mbtype-han-font-priority)
      (dolist (language mbtype-han-font-priority)
        (when (memq language mbtype--cjk-languages)
          (dolist (spec (alist-get language resolved))
            (unless (member spec shared)
              (push spec shared))))))
    (setq shared (nreverse shared))
    (push (cons 'shared shared) resolved)
    (when shared
      (dolist (range (mbtype--shared-ranges))
        (push (cons range shared) mappings)))
    (dolist (entry mbtype--language-scripts)
      (when-let* ((specs (alist-get (car entry) resolved)))
        (push (cons (cdr entry) specs) mappings)))
    (let* ((sym-cands (mbtype--role-candidates
                       mbtype-symbols-font
                       mbtype-symbols-fallbacks style))
           (sym-res (mbtype--resolve-list
                     sym-cands frame "Symbols" state))
           (emo-cands (mbtype--role-candidates
                       mbtype-emoji-font
                       mbtype-emoji-fallbacks style))
           (emo-res (mbtype--resolve-list
                     emo-cands frame "Emoji" state)))
      (setq rescales (append rescales
                             (plist-get sym-res :rescales)
                             (plist-get emo-res :rescales)))
      (when-let* ((specs (plist-get sym-res :specs)))
        (push (cons 'symbol specs) mappings))
      (when-let* ((specs (plist-get emo-res :specs)))
        (push (cons 'emoji specs) mappings))
      (push (cons 'symbols (plist-get sym-res :specs)) resolved)
      (push (cons 'emoji (plist-get emo-res :specs)) resolved))
    (when (proper-list-p mbtype-character-overrides)
      (dolist (entry mbtype-character-overrides)
        (when (and (consp entry)
                   (mbtype--valid-override-target-p (car entry)))
          (let* ((raw (mbtype--override-specs (cdr entry)))
                 (cands (delq nil (mapcar #'mbtype--normalize-spec
                                          raw)))
                 (res (mbtype--resolve-list
                       cands frame "override" state)))
            (setq rescales (append rescales
                                   (plist-get res :rescales)))
            (when-let* ((specs (plist-get res :specs)))
              (push (cons (car entry) specs) mappings))))))
    (list :resolved (nreverse resolved)
          :mappings (nreverse mappings)
          :rescales rescales)))

(defun mbtype--ensure-fontset (native mappings)
  "Return an owned fontset using NATIVE rules and MAPPINGS.
MAPPINGS is an alist of (TARGET . SPEC-PLISTS) entries."
  (let ((key (list native mappings)))
    (or (gethash key mbtype--fontsets)
        (let (name)
          (while (or (null name) (query-fontset name))
            (setq name
                  (format "-*-*-*-*-*-*-*-*-*-*-*-*-fontset-mbtype%d"
                          (cl-incf mbtype--fontset-number))))
          ;; The ordinary automatic fontset has Latin and catch-all
          ;; registry specs.  Preserve these, not a lossy query dump.
          (new-fontset
           name (when (cadr native)
                  (let ((spec (font-spec :registry (cadr native))))
                    (list (list 'latin spec) (list nil spec)))))
          (dolist (mapping mappings)
            (let ((range (car mapping))
                  (append nil))
              (dolist (spec (cdr mapping))
                (set-fontset-font name range
                                  (mbtype--font-spec-from-plist spec)
                                  nil append)
                (setq append 'append))))
          (puthash key name mbtype--fontsets)))))

(defun mbtype--style-default-weight (style)
  "Return the implicit weight for STYLE, or `unspecified'."
  (if (memq style '(bold bold-italic)) 'bold 'unspecified))

(defun mbtype--style-default-slant (style)
  "Return the implicit slant for STYLE, or `unspecified'."
  (if (memq style '(italic bold-italic)) 'italic 'unspecified))

(defun mbtype--prepare (frame state)
  "Resolve desired settings for FRAME without changing its faces.
Record missing fonts and unsupported mappings in STATE."
  (let* ((mono-reg (mbtype--resolve-category
                    frame 'monospace 'regular state))
         (mappings (plist-get mono-reg :mappings))
         (rescales (copy-sequence (plist-get mono-reg :rescales)))
         (latin-spec (mbtype--style-spec
                      mbtype-monospace-font 'regular))
         plans)
    (dolist (face mbtype--faces)
      (let* ((resolved (mbtype--resolve-spec latin-spec frame face))
             (family (and resolved
                          (plist-get (plist-get resolved :spec)
                                     :family)))
             (cjk (mbtype--slot state face :fontset))
             (base (mbtype--slot-baseline cjk))
             fontset)
        (when resolved
          (when-let* ((scale (mbtype--rescale-entry resolved)))
            (push scale rescales)))
        (when (and latin-spec (not family))
          (mbtype--notice state "%s: unavailable Latin font %s"
                          face (plist-get latin-spec :family)))
        ;; An unspecified binding already inherits the frame fontset.
        ;; The native setter cannot restore an unspecified binding.
        (when (and mappings (stringp base)
                   (not (eq (mbtype--slot-status cjk) 'released)))
          (if-let* ((native (mbtype--native-fontset base frame)))
              (setq fontset (mbtype--ensure-fontset native mappings))
            (mbtype--notice state "%s: custom fontset retained"
                            face)))
        (push (list face family fontset) plans)))
    (list :plans (nreverse plans)
          :rescales rescales)))

(defun mbtype--apply-categories (frame state rescales)
  "Configure owned category and baseline style faces on FRAME.
Record active fontsets and accumulated RESCALES in STATE."
  (let* ((default-family (mbtype--slot state 'default :family))
         (default-cjk (mbtype--slot state 'default :fontset))
         (base-fontset (mbtype--slot-baseline default-cjk))
         (native (and (stringp base-fontset)
                      (mbtype--native-fontset base-fontset frame)))
         (mono-reg-spec (mbtype--style-spec
                         mbtype-monospace-font 'regular))
         fontsets)
    (dolist (category mbtype--categories)
      (dolist (style mbtype--styles)
        (let* ((latin-spec (mbtype--style-spec
                            (mbtype--latin-option category) style))
               (latin-res (mbtype--resolve-spec latin-spec frame))
               (latin-plist (and latin-res
                                 (plist-get latin-res :spec)))
               (cat-res (mbtype--resolve-category
                         frame category style))
               (mappings (plist-get cat-res :mappings))
               (fontset (and native mappings
                             (mbtype--ensure-fontset native
                                                     mappings)))
               (own-face (mbtype-category-face category style)))
          (when latin-res
            (when-let* ((scale (mbtype--rescale-entry latin-res)))
              (push scale rescales)))
          (setq rescales (append (plist-get cat-res :rescales)
                                 rescales))
          (when fontset
            (push (cons (cons category style) fontset) fontsets))
          (set-face-attribute
           own-face frame
           :family (or (plist-get latin-plist :family) 'unspecified)
           :weight (or (plist-get latin-plist :weight)
                       (mbtype--style-default-weight style))
           :slant (or (plist-get latin-plist :slant)
                      (mbtype--style-default-slant style))
           :width (or (plist-get latin-plist :width) 'unspecified)
           :foundry (or (plist-get latin-plist :foundry)
                        'unspecified))
          (cond
           (fontset
            (set-face-attribute own-face frame :fontset fontset))
           ((and (stringp base-fontset)
                 (stringp (face-attribute own-face :fontset frame
                                          nil)))
            (set-face-attribute own-face frame :fontset
                                base-fontset)))
          (when (and (eq category 'monospace)
                     (assq style mbtype--baseline-style-faces))
            (let* ((base-face
                    (alist-get style mbtype--baseline-style-faces))
                   (family-owned
                    (not (eq (mbtype--slot-status default-family)
                             'released)))
                   (fontset-owned
                    (not (eq (mbtype--slot-status default-cjk)
                             'released)))
                   (diff-family
                    (and family-owned latin-plist
                         (not (equal (plist-get latin-plist :family)
                                     (plist-get mono-reg-spec
                                                :family)))
                         (plist-get latin-plist :family))))
              (set-face-attribute
               base-face frame
               :family (or diff-family 'unspecified)
               :weight (or (and family-owned
                                (plist-get latin-plist :weight))
                           'unspecified)
               :slant (or (and family-owned
                               (plist-get latin-plist :slant))
                          'unspecified)
               :width (or (and family-owned
                               (plist-get latin-plist :width))
                          'unspecified)
               :foundry (or (and family-owned
                                 (plist-get latin-plist :foundry))
                            'unspecified))
              (cond
               ((and fontset-owned fontset)
                (set-face-attribute base-face frame :fontset fontset))
               ((and (stringp base-fontset)
                     (stringp (face-attribute base-face :fontset frame
                                              nil)))
                (set-face-attribute base-face frame :fontset
                                    base-fontset))))))))
    (setf (mbtype--state-fontsets state) (nreverse fontsets)
          (mbtype--state-rescales state) (nreverse rescales))))

(defun mbtype--ui-raw-baseline (frame state face attribute)
  "Return the unmapped baseline ATTRIBUTE of FACE on FRAME."
  (let ((slot (mbtype--ui-slot state face attribute)))
    (cond
     ((and slot (not (eq (mbtype--slot-status slot) 'released)))
      (mbtype--slot-baseline slot))
     ((facep face) (face-attribute face attribute frame nil))
     (t 'unspecified))))

(defun mbtype--ui-effective-baseline (frame state face attr
                                            &optional visited)
  "Return effective baseline ATTR for FACE on FRAME using STATE.
VISITED guards against cycles in face inheritance."
  (when (and (facep face) (not (memq face visited)))
    (let ((val (mbtype--ui-raw-baseline frame state face attr)))
      (if (and val (not (eq val 'unspecified)))
          val
        (let* ((inh (mbtype--ui-raw-baseline frame state face
                                             :inherit))
               (parents (cond
                         ((or (null inh) (eq inh 'unspecified)) nil)
                         ((symbolp inh) (list inh))
                         ((listp inh) inh)))
               (owned (mapcar #'cdr mbtype--category-faces))
               (seen (cons face visited)))
          (cl-some (lambda (parent)
                     (unless (memq parent owned)
                       (mbtype--ui-effective-baseline
                        frame state parent attr seen)))
                   parents))))))

(defun mbtype--ui-baseline-style (frame state face)
  "Return the style symbol matching FACE's baseline on FRAME."
  (let* ((weight (mbtype--ui-effective-baseline frame state face
                                                :weight))
         (slant (mbtype--ui-effective-baseline frame state face
                                               :slant))
         (bold (memq weight mbtype--bold-weights))
         (italic (memq slant mbtype--italic-slants)))
    (cond
     ((and bold italic) 'bold-italic)
     (bold 'bold)
     (italic 'italic)
     (t 'regular))))

(defun mbtype--prepend-inherit (own-face baseline)
  "Return a `:inherit' value placing OWN-FACE ahead of BASELINE."
  (cond
   ((or (null baseline) (eq baseline 'unspecified)) own-face)
   ((symbolp baseline)
    (if (eq baseline own-face) own-face (list own-face baseline)))
   ((listp baseline)
    (cons own-face (remq own-face baseline)))
   (t own-face)))

(defun mbtype--ui-inherits-non-mono-p (frame state face
                                             &optional visited)
  "Return non-nil if FACE inherits a non-monospace UI face on FRAME."
  (when (and (facep face) (not (memq face visited)))
    (let* ((inh (mbtype--ui-raw-baseline frame state face :inherit))
           (parents (cond
                     ((or (null inh) (eq inh 'unspecified)) nil)
                     ((symbolp inh) (list inh))
                     ((listp inh) inh)))
           (seen (cons face visited)))
      (cl-some (lambda (parent)
                 (let ((cat (alist-get parent mbtype-ui-face-alist)))
                   (or (and cat (not (eq cat 'monospace)))
                       (mbtype--ui-inherits-non-mono-p
                        frame state parent seen))))
               parents))))

(defun mbtype--desired-ui-faces ()
  "Return deduplicated defined (FACE . CATEGORY) pairs to manage."
  (let (result seen)
    (dolist (entry mbtype-ui-face-alist)
      (let ((face (car entry))
            (category (cdr entry)))
        (when (and (not (memq face mbtype--faces))
                   (not (memq face seen))
                   (facep face))
          (push face seen)
          (push (cons face category) result))))
    (nreverse result)))

(defun mbtype--apply-ui-face (frame state face category)
  "Apply CATEGORY to UI FACE on FRAME using STATE."
  (let* ((style (mbtype--ui-baseline-style frame state face))
         (own-face (mbtype-category-face category style))
         (latin-spec (mbtype--style-spec
                      (mbtype--latin-option category) style))
         (latin-res (mbtype--resolve-spec latin-spec frame))
         (latin-plist (and latin-res (plist-get latin-res :spec)))
         (own-fontset (alist-get (cons category style)
                                 (mbtype--state-fontsets state)
                                 nil nil #'equal))
         (guard-family
          (and (eq category 'monospace)
               (null latin-plist)
               (mbtype--ui-inherits-non-mono-p frame state face)
               (let ((df (face-attribute 'default :family frame)))
                 (and (stringp df) df)))))
    (if (not (or latin-plist own-fontset guard-family))
        (mbtype--restore-ui-face frame state face)
      (let* ((base-inh (mbtype--ui-raw-baseline frame state face
                                                :inherit))
             (base-fam (mbtype--ui-raw-baseline frame state face
                                                :family))
             (desired
              (list
               (cons :inherit
                     (and (or latin-plist own-fontset)
                          (mbtype--prepend-inherit own-face
                                                   base-inh)))
               (cons :family
                     (or guard-family
                         (and (plist-get latin-plist :family)
                              (not (eq base-fam 'unspecified))
                              (plist-get latin-plist :family)))))))
        (dolist (attr '(:weight :slant :width :foundry))
          (let ((base (mbtype--ui-raw-baseline frame state face attr))
                (val (plist-get latin-plist attr)))
            (push (cons attr
                        (and val (not (eq base 'unspecified)) val))
                  desired)))
        (dolist (attr mbtype--ui-attributes)
          (when-let* ((slot (mbtype--ui-slot state face attr)))
            (unless (eq (mbtype--slot-status slot) 'released)
              (let ((value (alist-get attr desired)))
                (cond
                 (value (mbtype--write frame slot value))
                 ((eq (mbtype--slot-status slot) 'owned)
                  (mbtype--set frame slot
                               (mbtype--slot-baseline slot))
                  (setf (mbtype--slot-status slot) nil)))))))))))

(defun mbtype--apply-ui-faces (frame state)
  "Reconcile configured UI and heading faces on FRAME using STATE."
  (let ((desired (mbtype--desired-ui-faces))
        existing)
    (dolist (slot (mbtype--state-ui-slots state))
      (cl-pushnew (mbtype--slot-face slot) existing :test #'eq))
    (dolist (face existing)
      (unless (assq face desired)
        (mbtype--restore-ui-face frame state face)))
    (setf (mbtype--state-ui-slots state)
          (cl-remove-if
           (lambda (slot)
             (and (not (assq (mbtype--slot-face slot) desired))
                  (null (mbtype--slot-status slot))))
           (mbtype--state-ui-slots state)))
    (dolist (entry desired)
      (mbtype--ensure-ui-slots state (car entry)))
    (mbtype--check-slot-list frame state
                             (mbtype--state-ui-slots state))
    (dolist (entry desired)
      (mbtype--apply-ui-face frame state (car entry) (cdr entry)))))

(defun mbtype--apply (frame)
  "Apply typography to eligible FRAME, preserving external edits."
  (let ((state (mbtype--state frame)))
    (setf (mbtype--state-issues state) nil)
    (mbtype--check-ownership frame state)
    (condition-case error
        (let ((prepared (mbtype--prepare frame state)))
          (dolist (plan (plist-get prepared :plans))
            (apply #'mbtype--update-face frame state plan))
          (mbtype--apply-categories
           frame state (plist-get prepared :rescales))
          (mbtype--apply-ui-faces frame state))
      ((error quit)
       (mbtype--restore frame state)
       (mbtype--notice state "Application failed: %s"
                       (error-message-string error))
       (signal (car error) (cdr error))))))

;;; Lifecycle

(defun mbtype--refresh-prose-buffers ()
  "Reapply `mbtype-prose-mode' remappings in active prose buffers."
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (bound-and-true-p mbtype-prose-mode)
        (mbtype--apply-prose)))))

(defun mbtype--refresh-frames ()
  "Reconcile typography on existing frames."
  (maphash (lambda (frame state)
             (unless (mbtype--eligible-p frame)
               (mbtype--restore frame state)
               (remhash frame mbtype--frames)))
           mbtype--frames)
  (dolist (frame (frame-list))
    (when (mbtype--eligible-p frame)
      (mbtype--apply frame)))
  (mbtype--sync-rescales)
  (mbtype--refresh-prose-buffers)
  (run-hooks 'mbtype-after-refresh-hook))

;;;###autoload
(defun mbtype-refresh ()
  "Apply font configuration to eligible frames.
Keep externally changed attributes until the next mode enable cycle.
When the mode is disabled, do not change appearance."
  (interactive)
  (mbtype--validate-options)
  (if mbtype-mode
      (unless mbtype--theme-changing
        (mbtype--refresh-frames))
    (when (called-interactively-p 'interactive)
      (message "MBType mode is disabled"))))

(defun mbtype--after-load (_file)
  "Apply newly defined UI faces on managed frames after library load."
  (when (and mbtype-mode (not mbtype--theme-changing)
             mbtype-ui-face-alist)
    (let ((desired (mbtype--desired-ui-faces)))
      (when desired
        (maphash
         (lambda (frame state)
           (when (and (mbtype--eligible-p frame)
                      (cl-some
                       (lambda (entry)
                         (not (mbtype--ui-slot state (car entry)
                                               :inherit)))
                       desired))
             (condition-case error
                 (mbtype--apply-ui-faces frame state)
               (error
                (message "MBType: %s"
                         (error-message-string error))))))
         mbtype--frames)))))

(defun mbtype--new-frame (frame)
  "Set up FRAME without changing other frames."
  (when (and mbtype-mode (not mbtype--theme-changing)
             (mbtype--eligible-p frame))
    (condition-case error
        (progn
          (mbtype--apply frame)
          (mbtype--sync-rescales))
      (error
       (message "MBType: %s" (error-message-string error))))))

(defun mbtype--delete-frame (frame)
  "Forget restoration records for deleted FRAME."
  (remhash frame mbtype--frames)
  (mbtype--sync-rescales))

(defun mbtype--around-theme (function &rest arguments)
  "Run theme FUNCTION with ARGUMENTS outside owned face settings."
  (if (or (not mbtype-mode) mbtype--theme-changing)
      (apply function arguments)
    (let ((mbtype--theme-changing t))
      (mbtype--remove-remappings)
      (maphash #'mbtype--restore mbtype--frames)
      (mbtype--sync-rescales)
      (unwind-protect
          (apply function arguments)
        (when mbtype-mode
          ;; Cleanup must not mask an error from the theme operation.
          (condition-case error
              (progn
                (mbtype--refresh-frames)
                (mbtype--install-remappings))
            (error
             (message "MBType: %s"
                      (error-message-string error)))))))))

(defun mbtype--disable ()
  "Remove active typography and lifecycle registrations."
  (remove-hook 'after-load-functions #'mbtype--after-load)
  (remove-hook 'after-make-frame-functions #'mbtype--new-frame)
  (remove-hook 'delete-frame-functions #'mbtype--delete-frame)
  (advice-remove 'enable-theme #'mbtype--around-theme)
  (advice-remove 'disable-theme #'mbtype--around-theme)
  (mbtype--remove-remappings)
  (let (failure)
    (maphash
     (lambda (frame state)
       (condition-case error
           (progn
             (mbtype--restore frame state)
             (remhash frame mbtype--frames))
         (error (unless failure (setq failure error)))))
     mbtype--frames)
    (mbtype--sync-rescales)
    ;; Keep failed records so another disable can retry restoration.
    (when failure
      (signal (car failure) (cdr failure)))))

;;;###autoload
(define-minor-mode mbtype-mode
  "Set Latin and CJK typography across categories on graphical frames.
Disabling restores still-owned settings and preserves later edits."
  :global t
  :group 'mbtype
  (if (not mbtype-mode)
      (mbtype--disable)
    (condition-case error
        (progn
          (mbtype-refresh)
          (mbtype--install-remappings)
          (add-hook 'after-load-functions #'mbtype--after-load)
          (add-hook 'after-make-frame-functions
                    #'mbtype--new-frame 90)
          (add-hook 'delete-frame-functions #'mbtype--delete-frame)
          (advice-add 'enable-theme :around #'mbtype--around-theme)
          (advice-add 'disable-theme :around #'mbtype--around-theme))
      ((error quit)
       (setq mbtype-mode nil)
       (condition-case cleanup
           (mbtype--disable)
         (error (message "MBType cleanup: %s"
                         (error-message-string cleanup))))
       (signal (car error) (cdr error))))))

;;; Prose mode

(defun mbtype--remove-prose ()
  "Remove `mbtype-prose-mode' remappings from the current buffer."
  (dolist (cookie mbtype--prose-cookies)
    (face-remap-remove-relative cookie))
  (setq mbtype--prose-cookies nil))

(defun mbtype--apply-prose ()
  "Install `mbtype-prose-mode' remappings in the current buffer."
  (unless (or (null mbtype-prose-height)
              (and (numberp mbtype-prose-height)
                   (> mbtype-prose-height 0)))
    (user-error "Prose height must be nil or a positive number"))
  (mbtype--remove-prose)
  (let ((cookies nil))
    (push (if mbtype-prose-height
              (face-remap-add-relative
               'default 'mbtype-serif-face
               (list :height mbtype-prose-height))
            (face-remap-add-relative 'default 'mbtype-serif-face))
          cookies)
    (push (face-remap-add-relative 'variable-pitch 'mbtype-serif-face)
          cookies)
    (push (face-remap-add-relative 'bold 'mbtype-serif-bold-face)
          cookies)
    (push (face-remap-add-relative 'italic 'mbtype-serif-italic-face)
          cookies)
    (push (face-remap-add-relative
           'bold-italic 'mbtype-serif-bold-italic-face)
          cookies)
    (push (face-remap-add-relative
           'fixed-pitch 'mbtype-monospace-face '(:height 1.0))
          cookies)
    (setq mbtype--prose-cookies (nreverse cookies))))

;;;###autoload
(define-minor-mode mbtype-prose-mode
  "Use MBType Serif typography for prose in the current buffer.
Remap body text and emphasis to Serif while keeping inline
`fixed-pitch' text in Monospace scaled to follow prose size.
Disabling restores only this buffer."
  :group 'mbtype
  (if (not mbtype-prose-mode)
      (mbtype--remove-prose)
    (condition-case error
        (mbtype--apply-prose)
      ((error quit)
       (setq mbtype-prose-mode nil)
       (mbtype--remove-prose)
       (signal (car error) (cdr error))))))

;;; Diagnostics

(defun mbtype--override-matches-p (target character)
  "Return non-nil if override TARGET matches CHARACTER."
  (cond
   ((characterp target) (= target character))
   ((consp target) (<= (car target) character (cdr target)))
   ((symbolp target) (eq target (aref char-script-table character)))))

(defun mbtype--character-override-entry (character)
  "Return the last matching override entry for CHARACTER, or nil."
  (when (and character (proper-list-p mbtype-character-overrides))
    (let (matched)
      (dolist (entry mbtype-character-overrides)
        (when (and (consp entry)
                   (mbtype--valid-override-target-p (car entry))
                   (mbtype--override-matches-p (car entry) character))
          (setq matched entry)))
      matched)))

(defun mbtype--flatten-faces (faces)
  "Return a flat list of face symbols referenced by FACES."
  (cond
   ((null faces) nil)
   ((symbolp faces) (list faces))
   ((and (consp faces) (keywordp (car faces))) nil)
   ((listp faces)
    (apply #'append (mapcar #'mbtype--flatten-faces faces)))))

(defun mbtype--face-category-from-inherit (face frame)
  "Return (CATEGORY . STYLE) inherited by FACE on FRAME, or nil."
  (when (facep face)
    (let* ((inh (face-attribute face :inherit frame nil))
           (parents (cond
                     ((or (null inh) (eq inh 'unspecified)) nil)
                     ((symbolp inh) (list inh))
                     ((listp inh) inh))))
      (cl-some (lambda (parent)
                 (car (rassq parent mbtype--category-faces)))
               parents))))

(defun mbtype--category-context (faces &optional frame)
  "Infer (CATEGORY . STYLE) active for FACES on FRAME."
  (let* ((frame (or frame (selected-frame)))
         (flat (mbtype--flatten-faces faces))
         (expanded
          (apply #'append
                 (mapcar (lambda (face)
                           (let ((mapped (assq face
                                               face-remapping-alist)))
                             (if mapped
                                 (mbtype--flatten-faces (cdr mapped))
                               (list face))))
                         flat)))
         (direct
          (or (cl-some (lambda (face)
                         (car (rassq face mbtype--category-faces)))
                       expanded)
              (cl-some (lambda (face)
                         (mbtype--face-category-from-inherit
                          face frame))
                       flat))))
    (if direct
        direct
      (let* ((def-map (mbtype--flatten-faces
                       (cdr (assq 'default face-remapping-alist))))
             (base-cat
              (or (cl-some (lambda (face)
                             (caar (rassq face
                                          mbtype--category-faces)))
                           def-map)
                  'monospace))
             (style
              (cond
               ((memq 'bold-italic flat) 'bold-italic)
               ((and (memq 'bold flat) (memq 'italic flat))
                'bold-italic)
               ((memq 'italic flat) 'italic)
               ((memq 'bold flat) 'bold)
               (t 'regular))))
        (cons base-cat style)))))

(defun mbtype--target-for-char (character)
  "Return the typography target symbol governing CHARACTER, or nil."
  (when character
    (let ((script (aref char-script-table character)))
      (cond
       ((mbtype--character-override-entry character) 'override)
       ((car (rassq script mbtype--language-scripts)))
       ((or (eq script 'han) (mbtype--shared-punctuation-p character))
        'shared)
       ((eq script 'emoji) 'emoji)
       ((eq script 'symbol) 'symbols)))))

(defun mbtype--spec-family-match-p (family spec)
  "Return non-nil if observed FAMILY matches normalized SPEC."
  (when-let* ((candidate (plist-get spec :family)))
    (string-equal-ignore-case family candidate)))

(defun mbtype--match-candidates (family candidates label)
  "Describe if FAMILY matches one of normalized CANDIDATES for LABEL."
  (when candidates
    (let ((index (cl-position family candidates
                              :test #'mbtype--spec-family-match-p)))
      (cond
       ((eql index 0) (format "Matches %s primary" label))
       (index (format "Matches %s fallback %d" label index))))))

(defun mbtype--describe-match (family target category style character)
  "Describe how observed FAMILY matches TARGET for CATEGORY/STYLE."
  (cond
   ((eq target 'override)
    (when-let* ((entry (mbtype--character-override-entry character))
                (raw (mbtype--override-specs (cdr entry)))
                (cands (delq nil (mapcar #'mbtype--normalize-spec
                                         raw))))
      (mbtype--match-candidates family cands "override")))
   ((eq target 'shared)
    (when (proper-list-p mbtype-han-font-priority)
      (cl-some (lambda (language)
                 (when (memq language mbtype--cjk-languages)
                   (let* ((opts (mbtype--language-options
                                 category language))
                          (cands (mbtype--role-candidates
                                  (car opts) (cdr opts) style)))
                     (mbtype--match-candidates
                      family cands (mbtype--language-label
                                    language)))))
               mbtype-han-font-priority)))
   ((memq target mbtype--cjk-languages)
    (let* ((opts (mbtype--language-options category target))
           (cands (mbtype--role-candidates
                   (car opts) (cdr opts) style)))
      (mbtype--match-candidates
       family cands (mbtype--language-label target))))
   ((eq target 'symbols)
    (mbtype--match-candidates
     family
     (mbtype--role-candidates
      mbtype-symbols-font mbtype-symbols-fallbacks style)
     "Symbols"))
   ((eq target 'emoji)
    (mbtype--match-candidates
     family
     (mbtype--role-candidates
      mbtype-emoji-font mbtype-emoji-fallbacks style)
     "Emoji"))
   (t
    (when-let* ((latin (mbtype--style-spec
                        (mbtype--latin-option category) style)))
      (mbtype--match-candidates
       family (list latin) (mbtype--category-label category))))))

(defun mbtype--format-specs (specs)
  "Return compact display names for resolved SPECS."
  (mapcar (lambda (spec)
            (if (or (plist-get spec :weight)
                    (plist-get spec :slant)
                    (plist-get spec :width)
                    (plist-get spec :foundry))
                spec
              (plist-get spec :family)))
          specs))

;;;###autoload
(defun mbtype-describe-at-point ()
  "Describe the actual font at point in the selected window.
Glyph advance is an isolated font metric, not composition width."
  (interactive)
  (let* ((window (selected-window))
         (frame (window-frame window))
         (character (char-after))
         (graphic (display-graphic-p frame))
         (font (and graphic character (font-at (point) window)))
         (glyph (and font
                     (aref (font-get-glyphs font 0 1
                                            (string character)) 0)))
         (faces (get-char-property (point) 'face))
         (context (mbtype--category-context faces frame))
         (category (car context))
         (style (cdr context))
         (prose (bound-and-true-p mbtype-prose-mode))
         (state (gethash frame mbtype--frames))
         (cat-res (and graphic
                       (mbtype--resolve-category
                        frame category style)))
         (resolved (plist-get cat-res :resolved))
         (override (mbtype--character-override-entry character))
         (override-res
          (and graphic override
               (let* ((raw (mbtype--override-specs (cdr override)))
                      (cands (delq nil
                                   (mapcar #'mbtype--normalize-spec
                                           raw))))
                 (plist-get (mbtype--resolve-list
                             cands frame "override")
                            :specs))))
         (buffer-name (buffer-name)))
    (with-help-window "*MBType*"
      (princ (format "Buffer: %s\nFrame: %s\n" buffer-name
                     (frame-parameter frame 'name)))
      (princ (format "Mode: %s; prose: %s; frame: %s\n"
                     (if mbtype-mode "enabled" "disabled")
                     (if prose "enabled" "disabled")
                     (if state "managed" "unmanaged")))
      (princ (format "Category: %s; style: %s\n" category style))
      (princ (format "Faces at point: %S\n" faces))
      (when character
        (princ (format
                "Character: %c (U+%04X); script: %s; columns: %s\n"
                character character
                (aref char-script-table character)
                (char-width character))))
      (if font
          (progn
            (princ (format "Actual font: %s\n" (font-xlfd-name font)))
            (dolist (property '(:family :weight :slant :size))
              (princ (format "%s: %s\n" property
                             (font-get font property))))
            (let* ((family (symbol-name (font-get font :family)))
                   (target (mbtype--target-for-char character))
                   (match (mbtype--describe-match
                           family target category style character)))
              (cond
               ((and (eq target 'shared)
                     (null mbtype-han-font-priority))
                (princ "Shared Han selection: native\n"))
               (match
                (princ (concat match "\n"))))))
        (princ (if graphic "Actual font: unavailable\n"
                 "Actual font: controlled by the terminal\n")))
      (when glyph
        (princ (format "Isolated glyph advance: %s px\n"
                       (aref glyph 4))))
      (when graphic
        (princ (format "Frame cell width: %s px\n"
                       (frame-char-width frame))))
      (princ (format "\nLatin choice: %S\nHan priority: %S\n"
                     (mbtype--latin-option category)
                     mbtype-han-font-priority))
      (when graphic
        (princ (format "Available shared Han candidates: %S\n"
                       (mbtype--format-specs
                        (alist-get 'shared resolved)))))
      (dolist (language mbtype--cjk-languages)
        (let* ((label (mbtype--language-label language))
               (options (mbtype--language-options category language)))
          (princ (format "%s choice: %S; fallbacks: %S\n"
                         label (car options) (cdr options)))
          (when graphic
            (princ (format "Available %s candidates: %S\n"
                           label
                           (mbtype--format-specs
                            (alist-get language resolved)))))))
      (when mbtype-symbols-font
        (princ (format "Symbols choice: %S; fallbacks: %S\n"
                       mbtype-symbols-font mbtype-symbols-fallbacks))
        (when graphic
          (princ (format "Available Symbols candidates: %S\n"
                         (mbtype--format-specs
                          (alist-get 'symbols resolved))))))
      (when mbtype-emoji-font
        (princ (format "Emoji choice: %S; fallbacks: %S\n"
                       mbtype-emoji-font mbtype-emoji-fallbacks))
        (when graphic
          (princ (format "Available Emoji candidates: %S\n"
                         (mbtype--format-specs
                          (alist-get 'emoji resolved))))))
      (when override
        (princ (format "Character override: %S\n" override))
        (when graphic
          (princ (format "Available override candidates: %S\n"
                         (mbtype--format-specs override-res)))))
      (dolist (issue (and state (mbtype--state-issues state)))
        (princ (concat "\n" issue "\n"))))))

(provide 'mbtype)
;;; mbtype.el ends here

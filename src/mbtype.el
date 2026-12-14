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

(defvar mbtype--face-alist-type
  '(alist :key-type (symbol :tag "Face")
          :value-type (choice (const :tag "Monospace" monospace)
                              (const :tag "Sans" sans)
                              (const :tag "Serif" serif)
                              (const :tag "Caps" caps)))
  "Customization widget type for (FACE . CATEGORY) face alists.")

(defcustom mbtype-monospace-font "Triplicate A Code"
  "Latin monospace font specification, or nil to leave it unchanged.
Accepts a font family string or a plist with keys `:family',
`:weight', `:slant', `:width', `:foundry', `:scale', `:fallbacks',
and per-style overrides `:regular', `:bold', `:italic', and
`:bold-italic'.  On `default' and `fixed-pitch', only `:family' is
applied so frame baseline weight, slant, and width remain preserved;
category and baseline emphasis faces apply all attributes."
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
  :type mbtype--face-alist-type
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

(defvar mbtype--core-faces '(default fixed-pitch)
  "Core baseline faces whose families and fontsets MBType manages.")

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

(defvar mbtype--shared-targets
  (cons 'han mbtype--shared-punctuation-ranges)
  "Fontset targets governed by `mbtype-han-font-priority'.")

(defvar mbtype--ui-attributes
  '(:inherit :family :weight :slant :width :foundry)
  "Face attributes MBType may manage on mapped UI and heading faces.")

(defvar mbtype--bold-weights
  '(semi-bold semibold demi-bold demibold demi bold
              extra-bold extrabold ultra-bold ultrabold
              black heavy ultra-heavy ultraheavy)
  "Face weights treated as bold when matching category styles.")

(defvar mbtype--italic-slants
  '(italic oblique reverse-italic reverse-oblique)
  "Face slants treated as italic when matching category styles.")

(cl-defstruct (mbtype--slot (:constructor mbtype--make-slot))
  face attribute baseline applied status)

(cl-defstruct (mbtype--state (:constructor mbtype--make-state))
  slots
  (ui-slots (make-hash-table :test #'eq))
  notices
  fontsets
  latin-specs
  rescales)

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

(defvar mbtype--suspended nil
  "Non-nil while MBType face ownership is temporarily suspended.")

(defvar mbtype-mode)

(defvar mbtype--rescale-specs nil
  "Last applied rescale specification alist owned by MBType.")

(defvar mbtype--ui-face-sources nil
  "Alist of adapter-registered UI face sources keyed by symbol.")

(defun mbtype--nonempty-string-p (value)
  "Return non-nil if VALUE is a nonempty string."
  (and (stringp value) (not (string-empty-p value))))

(defun mbtype--plist-p (value)
  "Return non-nil if VALUE is a nonempty keyword property list."
  (and (consp value)
       (proper-list-p value)
       (cl-evenp (length value))
       (cl-loop for (key _val) on value by #'cddr
                always (keywordp key))))

(defun mbtype--valid-spec-pair-p (key val &optional allow-fallbacks)
  "Return non-nil if font spec KEY and VAL are valid.
When ALLOW-FALLBACKS is non-nil, accept a `:fallbacks' list."
  (pcase key
    ((or :family :foundry) (mbtype--nonempty-string-p val))
    ((or :weight :slant :width)
     (and (symbolp val)
          (not (booleanp val))
          (not (keywordp val))
          (not (eq val 'unspecified))
          (not (null (ignore-errors (font-spec key val))))))
    (:scale (and (numberp val) (> val 0)))
    (:fallbacks (and allow-fallbacks
                     (proper-list-p val)
                     (cl-every #'mbtype--valid-spec-p val)))))

(defun mbtype--valid-spec-p (value &optional allow-fallbacks
                                   allow-missing-family)
  "Return non-nil if VALUE is a valid single-style font spec.
When ALLOW-FALLBACKS is non-nil, accept `:fallbacks'.  When
ALLOW-MISSING-FAMILY is non-nil, allow omitting `:family' so a
per-style override can inherit its role's top-level family."
  (cond
   ((mbtype--nonempty-string-p value) t)
   ((and (mbtype--plist-p value)
         (or allow-missing-family
             (mbtype--nonempty-string-p (plist-get value :family))))
    (cl-loop for (key val) on value by #'cddr
             always (mbtype--valid-spec-pair-p key val
                                               allow-fallbacks)))))

(defun mbtype--valid-role-spec-p (value)
  "Return non-nil if VALUE is a valid role font specification."
  (cond
   ((null value) t)
   ((mbtype--nonempty-string-p value) t)
   ((mbtype--plist-p value)
    (let* ((top-family (mbtype--nonempty-string-p
                        (plist-get value :family)))
           (has-family top-family))
      (and (cl-loop
            for (key val) on value by #'cddr
            always
            (if (memq key '(:regular :bold :italic :bold-italic))
                (progn
                  (when (or (mbtype--nonempty-string-p val)
                            (and (mbtype--plist-p val)
                                 (mbtype--nonempty-string-p
                                  (plist-get val :family))))
                    (setq has-family t))
                  (mbtype--valid-spec-p val t top-family))
              (mbtype--valid-spec-pair-p key val t)))
           has-family)))))

(defun mbtype--valid-override-target-p (target)
  "Return non-nil if TARGET is a valid character override target."
  (or (characterp target)
      (and (symbolp target)
           (memq target (char-table-extra-slot char-script-table 0)))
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

(defun mbtype--override-candidates (value)
  "Return normalized font spec candidates for override VALUE."
  (delq nil (mapcar #'mbtype--normalize-spec
                    (mbtype--override-specs value))))

(defun mbtype--symbol-label (symbol)
  "Return the capitalized display label for SYMBOL."
  (capitalize (symbol-name symbol)))

(defun mbtype--pick-plist (plist keys)
  "Return a new property list containing non-nil KEYS from PLIST."
  (let (result)
    (dolist (key keys)
      (when-let* ((value (plist-get plist key)))
        (setq result (plist-put result key value))))
    result))

(defun mbtype--valid-face-alist-p (alist)
  "Return non-nil if ALIST is a valid (FACE . CATEGORY) mapping."
  (and (proper-list-p alist)
       (cl-every (lambda (entry)
                   (and (consp entry)
                        (symbolp (car entry))
                        (not (booleanp (car entry)))
                        (memq (cdr entry) mbtype--categories)))
                 alist)))

(defun mbtype--inherit-list (value)
  "Normalize a face `:inherit' attribute VALUE to a list of faces."
  (cond
   ((or (null value) (eq value 'unspecified)) nil)
   ((symbolp value) (list value))
   ((listp value) value)))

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
   ((mbtype--plist-p spec)
    (mbtype--pick-plist
     spec '(:family :weight :slant :width :foundry :scale)))))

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
                (cl-loop for (key val) on norm-override by #'cddr
                         do (setq copy (plist-put copy key val)))
                copy))
             (t norm-override))))
      (when (mbtype--nonempty-string-p (plist-get merged :family))
        merged)))))

(defun mbtype--style-fallbacks (role-spec style)
  "Return inline `:fallbacks' from ROLE-SPEC for STYLE."
  (when (mbtype--plist-p role-spec)
    (let* ((override (plist-get role-spec
                                (alist-get style
                                           mbtype--style-keywords)))
           (override-fb (and (mbtype--plist-p override)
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

(defun mbtype--validate-prose-height ()
  "Signal a `user-error' if `mbtype-prose-height' is invalid."
  (unless (or (null mbtype-prose-height)
              (and (numberp mbtype-prose-height)
                   (> mbtype-prose-height 0)))
    (user-error "Prose height must be nil or a positive number")))

(defun mbtype--validate-options ()
  "Check configuration before changing any faces."
  (dolist (category mbtype--categories)
    (let ((latin (mbtype--latin-option category)))
      (unless (mbtype--valid-role-spec-p latin)
        (user-error "Invalid %s font specification"
                    (mbtype--symbol-label category))))
    (dolist (language mbtype--cjk-languages)
      (let* ((options (mbtype--language-options category language))
             (primary (car options))
             (fallbacks (cdr options)))
        (unless (mbtype--valid-role-spec-p primary)
          (user-error "Invalid %s %s font specification"
                      (mbtype--symbol-label language)
                      (mbtype--symbol-label category)))
        (unless (and (proper-list-p fallbacks)
                     (cl-every #'mbtype--valid-spec-p fallbacks))
          (user-error "Invalid %s %s fallbacks"
                      (mbtype--symbol-label language)
                      (mbtype--symbol-label category))))))
  (pcase-dolist
      (`(,label ,primary ,fallbacks)
       (list (list "Symbols" mbtype-symbols-font
                   mbtype-symbols-fallbacks)
             (list "Emoji" mbtype-emoji-font mbtype-emoji-fallbacks)))
    (unless (mbtype--valid-role-spec-p primary)
      (user-error "Invalid %s font specification" label))
    (unless (and (proper-list-p fallbacks)
                 (cl-every #'mbtype--valid-spec-p fallbacks))
      (user-error "Invalid %s fallbacks" label)))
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
  (unless (mbtype--valid-face-alist-p mbtype-ui-face-alist)
    (user-error "Invalid UI face category mapping"))
  (dolist (entry mbtype--ui-face-sources)
    (let ((variable (cdr entry)))
      (unless (and (symbolp variable) (not (booleanp variable))
                   (boundp variable)
                   (mbtype--valid-face-alist-p
                    (symbol-value variable)))
        (user-error "Invalid UI face category mapping for %s"
                    (car entry)))))
  (mbtype--validate-prose-height)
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

(defun mbtype--style-from-attrs (weight slant)
  "Return the MBType style symbol for face WEIGHT and SLANT."
  (let ((bold (memq weight mbtype--bold-weights))
        (italic (memq slant mbtype--italic-slants)))
    (cond
     ((and bold italic) 'bold-italic)
     (bold 'bold)
     (italic 'italic)
     (t 'regular))))

;;;###autoload
(defun mbtype-face-style (face &optional frame)
  "Return the MBType style symbol matching FACE on FRAME.
FRAME defaults to the selected frame.  On managed frames, inspect
captured baselines so MBType overrides on parent faces do not skew
the detected style."
  (let ((frame (or frame (selected-frame))))
    (cond
     ((not (facep face)) 'regular)
     ((when-let* ((state (gethash frame mbtype--frames)))
        (mbtype--ui-baseline-style frame state face)))
     (t
      (mbtype--style-from-attrs
       (face-attribute face :weight frame t)
       (face-attribute face :slant frame t))))))

;;;###autoload
(defun mbtype-remap-faces (alist &optional frame)
  "Remap faces in ALIST to MBType categories in the current buffer.
ALIST maps (FACE . CATEGORY) pairs.  FRAME defaults to the selected
frame.  Return the list of remapping cookies."
  (unless (mbtype--valid-face-alist-p alist)
    (user-error "Invalid face category mapping"))
  (let ((frame (or frame (selected-frame)))
        seen cookies)
    (dolist (entry alist)
      (let ((face (car entry))
            (category (cdr entry)))
        (unless (memq face seen)
          (push face seen)
          (push (face-remap-add-relative
                 face
                 (mbtype-category-face
                  category (mbtype-face-style face frame)))
                cookies))))
    (nreverse cookies)))

(defun mbtype--frame-eligible-p (frame)
  "Return non-nil if FRAME is eligible for typography."
  (and (frame-live-p frame)
       (display-graphic-p frame)
       (funcall mbtype-frame-predicate frame)))

(defun mbtype--read-slot (frame slot)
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

(defun mbtype--frame-state (frame)
  "Return the restoration state for FRAME, creating it if needed."
  (or (gethash frame mbtype--frames)
      (let (slots)
        (dolist (face mbtype--core-faces)
          (dolist (attribute '(:family :foundry :fontset))
            (push (mbtype--make-slot
                   :face face
                   :attribute attribute) slots)))
        (puthash frame (mbtype--make-state :slots (nreverse slots))
                 mbtype--frames))))

(defun mbtype--find-slot (slots face attribute)
  "Find FACE's ATTRIBUTE record in SLOTS."
  (cl-find-if (lambda (slot)
                (and (eq face (mbtype--slot-face slot))
                     (eq attribute (mbtype--slot-attribute slot))))
              slots))

(defun mbtype--core-slot (state face attribute)
  "Find core FACE's ATTRIBUTE record in STATE."
  (mbtype--find-slot (mbtype--state-slots state) face attribute))

(defun mbtype--ui-slot (state face attribute)
  "Find UI FACE's ATTRIBUTE record in STATE."
  (when-let* ((slots (gethash face (mbtype--state-ui-slots state))))
    (mbtype--find-slot slots face attribute)))

(defun mbtype--ensure-ui-slots (state face)
  "Ensure STATE tracks UI attributes for defined FACE."
  (when (facep face)
    (let ((table (mbtype--state-ui-slots state)))
      (unless (gethash face table)
        (puthash face
                 (mapcar (lambda (attribute)
                           (mbtype--make-slot
                            :face face
                            :attribute attribute))
                         mbtype--ui-attributes)
                 table)))))

(defun mbtype--notice (state format-string &rest arguments)
  "Record FORMAT-STRING with ARGUMENTS in STATE."
  (cl-pushnew (apply #'format format-string arguments)
              (mbtype--state-notices state) :test #'equal))

(defun mbtype--check-slot-list (frame state slots)
  "Capture baselines and release externally changed SLOTS on FRAME.
Record released slot notices in STATE."
  (dolist (slot slots)
    (when (facep (mbtype--slot-face slot))
      (let ((value (mbtype--read-slot frame slot)))
        (cond
         ((null (mbtype--slot-status slot))
          (setf (mbtype--slot-baseline slot) value
                (mbtype--slot-status slot) 'observed))
         ((and (eq (mbtype--slot-status slot) 'observed)
               (not (equal value (mbtype--slot-baseline slot))))
          (setf (mbtype--slot-status slot) 'released))
         ((and (eq (mbtype--slot-status slot) 'owned)
               (not (equal value (mbtype--slot-applied slot))))
          (setf (mbtype--slot-status slot) 'released))))
      (when (eq (mbtype--slot-status slot) 'released)
        (mbtype--notice state "%s %s: changed outside MBType"
                        (mbtype--slot-face slot)
                        (mbtype--slot-attribute slot))))))

(defun mbtype--check-ui-slots (frame state)
  "Capture baselines and detect external UI edits on FRAME in STATE."
  (maphash (lambda (_face slots)
             (mbtype--check-slot-list frame state slots))
           (mbtype--state-ui-slots state)))

(defun mbtype--check-ownership (frame state)
  "Capture baselines and release externally changed slots on FRAME.
Update STATE before writing any attributes."
  (mbtype--check-slot-list frame state (mbtype--state-slots state))
  (mbtype--check-ui-slots frame state))

(defun mbtype--apply-slot (frame slot value)
  "Set SLOT on FRAME to VALUE if it differs."
  (unless (equal value (mbtype--read-slot frame slot))
    (if (eq (mbtype--slot-attribute slot) :fontset)
        (mbtype--set-fontset (mbtype--slot-face slot) frame value)
      (set-face-attribute (mbtype--slot-face slot) frame
                          (mbtype--slot-attribute slot) value))))

(defun mbtype--write-slot (frame slot value)
  "Write VALUE on FRAME using SLOT's captured baseline."
  (setf (mbtype--slot-status slot) 'owned)
  (unwind-protect
      (mbtype--apply-slot frame slot value)
    (setf (mbtype--slot-applied slot)
          (mbtype--read-slot frame slot))))

(defun mbtype--restore-slot (frame slot)
  "Restore SLOT on FRAME if it is still owned by MBType."
  (when (and (facep (mbtype--slot-face slot))
             (eq (mbtype--slot-status slot) 'owned))
    (mbtype--apply-slot frame slot (mbtype--slot-baseline slot))
    (setf (mbtype--slot-status slot) 'observed)))

(defun mbtype--set-core-family (frame face family foundry)
  "Set core FACE's `:family' to FAMILY on FRAME, updating `:foundry'.
Only pass `:foundry' when FOUNDRY is non-nil and differs from FACE's
current foundry, because passing an unchanged `:foundry' alongside
`:family' can leave `default's `:font' as an unrealized `font-spec'."
  (let ((cur-fam (face-attribute face :family frame nil))
        (cur-fnd (face-attribute face :foundry frame nil)))
    (cond
     ((and foundry (not (equal foundry cur-fnd)))
      (set-face-attribute face frame :foundry foundry :family family))
     ((not (equal family cur-fam))
      (set-face-attribute face frame :family family)))))

(defun mbtype--update-core-face (frame state face family foundry
                                       fontset)
  "Apply FAMILY, FOUNDRY, and FONTSET to core FACE on FRAME.
Use STATE for ownership tracking; nil values restore owned attributes
while preserving external edits."
  (let* ((latin (mbtype--core-slot state face :family))
         (foundry-slot (mbtype--core-slot state face :foundry))
         (fontset-slot (mbtype--core-slot state face :fontset))
         (binding (if (eq (mbtype--slot-status fontset-slot)
                          'released)
                      (mbtype--read-slot frame fontset-slot)
                    (mbtype--slot-baseline fontset-slot)))
         ready)
    (unwind-protect
        (progn
          (unless (eq (mbtype--slot-status latin) 'released)
            (if family
                (let ((target-foundry
                       (and (not (eq (mbtype--slot-status
                                      foundry-slot)
                                     'released))
                            (not (eq (mbtype--slot-baseline
                                      foundry-slot)
                                     'unspecified))
                            foundry)))
                  (setf (mbtype--slot-status latin) 'owned)
                  (when target-foundry
                    (setf (mbtype--slot-status foundry-slot) 'owned))
                  (unwind-protect
                      (mbtype--set-core-family
                       frame face family target-foundry)
                    (setf (mbtype--slot-applied latin)
                          (mbtype--read-slot frame latin))
                    (when target-foundry
                      (setf (mbtype--slot-applied foundry-slot)
                            (mbtype--read-slot frame foundry-slot)))))
              (when (eq (mbtype--slot-status latin) 'owned)
                (let ((restore-foundry
                       (and (eq (mbtype--slot-status foundry-slot)
                                'owned)
                            (mbtype--slot-baseline foundry-slot))))
                  (mbtype--set-core-family
                   frame face (mbtype--slot-baseline latin)
                   restore-foundry)
                  (setf (mbtype--slot-status latin) 'observed)
                  (when restore-foundry
                    (setf (mbtype--slot-status foundry-slot)
                          'observed))))))
          (setq ready t))
      ;; A family write can replace the frame fontset, even if it
      ;; signals.  Restore the binding before an outer rollback.
      (if (and ready fontset
               (not (eq (mbtype--slot-status fontset-slot)
                        'released)))
          (mbtype--write-slot frame fontset-slot fontset)
        (mbtype--apply-slot frame fontset-slot binding)
        (when (eq (mbtype--slot-status fontset-slot) 'owned)
          (setf (mbtype--slot-status fontset-slot) 'observed))))))

(defun mbtype--set-owned-fontset (frame face fontset fallback)
  "Set owned FACE's `:fontset' on FRAME to FONTSET or FALLBACK.
When FONTSET is nil, reset to FALLBACK only if FACE currently has a
string `:fontset'."
  (cond
   (fontset (set-face-attribute face frame :fontset fontset))
   ((and (stringp fallback)
         (stringp (face-attribute face :fontset frame nil)))
    (set-face-attribute face frame :fontset fallback))))

(defun mbtype--reset-owned-faces (frame state)
  "Reset MBType-owned category and baseline faces on FRAME in STATE."
  (let ((fallback (face-attribute 'default :fontset frame nil)))
    (dolist (face (append (mapcar #'cdr mbtype--category-faces)
                          (mapcar #'cdr
                                  mbtype--baseline-style-faces)))
      (set-face-attribute face frame
                          :family 'unspecified
                          :weight 'unspecified
                          :slant 'unspecified
                          :width 'unspecified
                          :foundry 'unspecified)
      (mbtype--set-owned-fontset frame face nil fallback))
    (setf (mbtype--state-fontsets state) nil
          (mbtype--state-latin-specs state) nil
          (mbtype--state-rescales state) nil)))

(defun mbtype--restore-ui-face (frame state face)
  "Restore still-owned UI attributes for FACE in STATE on FRAME."
  (dolist (slot (gethash face (mbtype--state-ui-slots state)))
    (mbtype--restore-slot frame slot)))

(defun mbtype--restore-ui-faces (frame state)
  "Restore all still-owned UI face attributes in STATE on FRAME."
  (maphash (lambda (_face slots)
             (dolist (slot slots)
               (mbtype--restore-slot frame slot)))
           (mbtype--state-ui-slots state)))

(defun mbtype--restore-frame (frame state)
  "Restore still-owned values in STATE on FRAME."
  (when (frame-live-p frame)
    (mbtype--check-ownership frame state)
    (mbtype--restore-ui-faces frame state)
    (dolist (face mbtype--core-faces)
      (mbtype--update-core-face frame state face nil nil nil))
    (mbtype--reset-owned-faces frame state)
    ;; Allow suspended operations to recapture fresh baselines.
    (dolist (slot (mbtype--state-slots state))
      (unless (eq (mbtype--slot-status slot) 'released)
        (setf (mbtype--slot-status slot) nil)))
    (maphash (lambda (_face slots)
               (dolist (slot slots)
                 (unless (eq (mbtype--slot-status slot) 'released)
                   (setf (mbtype--slot-status slot) nil))))
             (mbtype--state-ui-slots state))))

(defun mbtype--font-spec-from-plist (plist)
  "Create an Emacs `font-spec' from normalized PLIST."
  (let ((spec (font-spec :family (plist-get plist :family))))
    (dolist (attribute '(:weight :slant :width :foundry))
      (when-let* ((value (plist-get plist attribute)))
        (font-put spec attribute value)))
    spec))

(defun mbtype--resolve-spec (plist frame &optional face)
  "Resolve normalized font PLIST on FRAME, respecting FACE if given.
Return a resolved plist with `:spec', `:entity', and `:scale', or
nil if no installed font matches.  Keep family aliases in `:spec'."
  (when-let* ((family (and plist (plist-get plist :family))))
    (let ((spec (font-spec :family family)))
      (dolist (attribute '(:weight :slant :width :foundry))
        (let ((value (or (plist-get plist attribute)
                         (and face
                              (not (eq attribute :foundry))
                              (face-attribute face attribute frame
                                              'default)))))
          (when (and value (not (eq value 'unspecified)))
            (font-put spec attribute value))))
      (when-let* ((entity (car (list-fonts spec frame 1))))
        (list :spec (mbtype--pick-plist
                     plist '(:family :weight :slant :width :foundry))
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
      (when (plist-get spec :width)
        (when-let* ((width (font-get entity :width)))
          (setq key (plist-put key :width width))))
      (when (plist-get spec :foundry)
        (when-let* ((foundry (font-get entity :foundry)))
          (setq key (plist-put key :foundry (symbol-name foundry)))))
      (cons key (float scale)))))

(defun mbtype--sync-rescales ()
  "Reconcile owned `face-font-rescale-alist' entries across frames."
  (let (desired)
    (maphash
     (lambda (_frame state)
       (dolist (entry (mbtype--state-rescales state))
         (unless (assoc (car entry) desired)
           (push entry desired))))
     mbtype--frames)
    ;; Keep more specific keys (e.g. with :weight/:slant) ahead of
    ;; family-only entries so `face-font-rescale-alist' matches them.
    (setq desired
          (cl-stable-sort (nreverse desired) #'>
                          :key (lambda (entry) (length (car entry)))))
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
  (let (result)
    (dolist (entry alist)
      (let* ((face (car entry))
             (specs (cdr entry))
             (filtered
              (if (and (consp specs) (proper-list-p specs)
                       (not (keywordp (car specs))))
                  (let (kept)
                    (dolist (item specs)
                      (cond
                       ((rassq item mbtype--baseline-style-faces))
                       ((and (consp item) (proper-list-p item)
                             (= (length item) 2)
                             (rassq (car item)
                                    mbtype--baseline-style-faces))
                        (push (cadr item) kept))
                       (t (push item kept))))
                    (nreverse kept))
                specs)))
        (cond
         ((equal filtered specs) (push entry result))
         ((equal filtered (list face)) nil)
         (filtered (push (cons face filtered) result)))))
    (nreverse result)))

(defun mbtype--copy-remappings (alist)
  "Return a fresh spine copy of face-remapping ALIST."
  (mapcar (lambda (entry)
            (if (proper-list-p entry)
                (copy-sequence entry)
              (cons (car entry) (cdr entry))))
          alist))

(defun mbtype--detach-local-remappings (&rest _)
  "Copy shared default entries before buffer-local face remapping.
Emacs `face-remap-add-relative', `face-remap-set-base', and
`face-remap-reset-base' mutate alist entries in place, which would
otherwise alter global default remappings."
  (let ((default (default-value 'face-remapping-alist)))
    (when (and default
               (cl-some (lambda (cell) (memq cell default))
                        face-remapping-alist))
      (setq-local face-remapping-alist
                  (mbtype--copy-remappings face-remapping-alist)))))

(defun mbtype--insert-remappings (alist)
  "Return ALIST with MBType baseline style remappings inserted.
Combine each baseline style face with its trailing target face into a
single base entry so baseline weight/slant overrides apply while
relative buffer remappings still take priority over it."
  (let ((copy (mbtype--copy-remappings
               (mbtype--strip-remappings alist))))
    (dolist (entry (reverse mbtype--baseline-style-faces))
      (let* ((target (car entry))
             (own (cdr entry))
             (existing (assq target copy)))
        (if existing
            (let* ((raw (cdr existing))
                   (specs (if (and (consp raw) (proper-list-p raw)
                                   (not (keywordp (car raw))))
                              (copy-sequence raw)
                            (list raw))))
              (setcdr existing
                      (if (eq (car (last specs)) target)
                          (append (butlast specs)
                                  (list (list own target)))
                        (append specs (list own)))))
          (push (list target (list own target)) copy))))
    copy))

(defun mbtype--install-remappings ()
  "Install baseline style remappings globally and in local buffers."
  (setq-default face-remapping-alist
                (mbtype--insert-remappings
                 (default-value 'face-remapping-alist)))
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (local-variable-p 'face-remapping-alist)
        (setq face-remapping-alist
              (mbtype--insert-remappings face-remapping-alist))))))

(defun mbtype--remove-remappings ()
  "Remove MBType-owned global and inherited baseline remappings."
  (setq-default face-remapping-alist
                (mbtype--strip-remappings
                 (default-value 'face-remapping-alist)))
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (local-variable-p 'face-remapping-alist)
        (setq face-remapping-alist
              (mbtype--strip-remappings face-remapping-alist))))))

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

(defun mbtype--shared-punctuation-p (character)
  "Return non-nil if CHARACTER follows Han punctuation priority."
  (cl-some (lambda (bounds)
             (<= (car bounds) character (cdr bounds)))
           mbtype--shared-punctuation-ranges))

(defun mbtype--resolve-candidates (candidates frame label
                                              &optional state)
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
             (result (mbtype--resolve-candidates
                      candidates frame
                      (mbtype--symbol-label language) state)))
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
      (dolist (target mbtype--shared-targets)
        (push (cons target shared) mappings)))
    (dolist (entry mbtype--language-scripts)
      (when-let* ((specs (alist-get (car entry) resolved)))
        (push (cons (cdr entry) specs) mappings)))
    (pcase-dolist
        (`(,label ,key ,script ,primary ,fallbacks)
         (list (list "Symbols" 'symbols 'symbol
                     mbtype-symbols-font mbtype-symbols-fallbacks)
               (list "Emoji" 'emoji 'emoji
                     mbtype-emoji-font mbtype-emoji-fallbacks)))
      (let* ((cands (mbtype--role-candidates
                     primary fallbacks style))
             (res (mbtype--resolve-candidates cands frame label
                                              state))
             (specs (plist-get res :specs)))
        (setq rescales (append rescales (plist-get res :rescales)))
        (when specs
          (push (cons script specs) mappings))
        (push (cons key specs) resolved)))
    (when (proper-list-p mbtype-character-overrides)
      (dolist (entry mbtype-character-overrides)
        (when (and (consp entry)
                   (mbtype--valid-override-target-p (car entry)))
          (let* ((cands (mbtype--override-candidates (cdr entry)))
                 (res (mbtype--resolve-candidates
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

(defun mbtype--resolve-latin (role-spec style frame &optional face)
  "Resolve the first available Latin font for ROLE-SPEC and STYLE.
Resolve on FRAME, respecting FACE attributes when non-nil."
  (cl-some (lambda (spec) (mbtype--resolve-spec spec frame face))
           (mbtype--role-candidates role-spec nil style)))

(defun mbtype--prepare-frame (frame state)
  "Resolve desired settings for FRAME without changing its faces.
Record missing fonts and unsupported mappings in STATE."
  (let* ((mono-reg (mbtype--resolve-category
                    frame 'monospace 'regular state))
         (mappings (plist-get mono-reg :mappings))
         (latin-primary (mbtype--style-spec
                         mbtype-monospace-font 'regular))
         plans rescales)
    (dolist (face mbtype--core-faces)
      (let* ((resolved (mbtype--resolve-latin
                        mbtype-monospace-font 'regular frame face))
             (family (and resolved
                          (plist-get (plist-get resolved :spec)
                                     :family)))
             (foundry (and resolved
                           (or (plist-get (plist-get resolved :spec)
                                          :foundry)
                               (when-let* ((fnd
                                            (font-get
                                             (plist-get resolved
                                                        :entity)
                                             :foundry)))
                                 (symbol-name fnd)))))
             (fontset-slot (mbtype--core-slot state face :fontset))
             (base (mbtype--slot-baseline fontset-slot))
             fontset)
        (when resolved
          (when-let* ((scale (mbtype--rescale-entry resolved)))
            (push scale rescales)))
        (when (and latin-primary (not family))
          (mbtype--notice state "%s: unavailable Latin font %s"
                          face (plist-get latin-primary :family)))
        ;; An unspecified binding already inherits the frame fontset.
        ;; The native setter cannot restore an unspecified binding.
        (when (and mappings (stringp base)
                   (not (eq (mbtype--slot-status fontset-slot)
                            'released)))
          (if-let* ((native (mbtype--native-fontset base frame)))
              (setq fontset (mbtype--ensure-fontset native mappings))
            (mbtype--notice state "%s: custom fontset retained"
                            face)))
        (push (list face family foundry fontset) plans)))
    (list :plans (nreverse plans)
          :mono-reg mono-reg
          :rescales (nreverse rescales))))

(defun mbtype--apply-categories (frame state prepared)
  "Configure owned category and baseline style faces on FRAME.
Use PREPARED baseline resolutions and record active fontsets,
resolved Latin specs, and ordered rescales in STATE."
  (let* ((default-family (mbtype--core-slot state 'default :family))
         (default-fontset (mbtype--core-slot state 'default :fontset))
         (base-fontset (mbtype--slot-baseline default-fontset))
         (fontset-owned
          (not (eq (mbtype--slot-status default-fontset) 'released)))
         (fallback-fontset
          (if fontset-owned
              base-fontset
            (mbtype--read-slot frame default-fontset)))
         (native (and (stringp base-fontset)
                      (mbtype--native-fontset base-fontset frame)))
         (mono-reg (plist-get prepared :mono-reg))
         (rescales (nreverse (copy-sequence
                              (plist-get prepared :rescales))))
         fontsets latin-specs)
    (dolist (category mbtype--categories)
      (dolist (style mbtype--styles)
        (let* ((latin-res (mbtype--resolve-latin
                           (mbtype--latin-option category)
                           style frame))
               (latin-plist (and latin-res
                                 (plist-get latin-res :spec)))
               (cat-res (if (and (eq category 'monospace)
                                 (eq style 'regular))
                            mono-reg
                          (mbtype--resolve-category
                           frame category style)))
               (mappings (plist-get cat-res :mappings))
               (fontset (and native mappings
                             (mbtype--ensure-fontset native
                                                     mappings)))
               (own-face (mbtype-category-face category style))
               (key (cons category style)))
          (when latin-res
            (when-let* ((scale (mbtype--rescale-entry latin-res)))
              (push scale rescales)))
          (dolist (scale (plist-get cat-res :rescales))
            (push scale rescales))
          (when latin-plist
            (push (cons key latin-plist) latin-specs))
          (when fontset
            (push (cons key fontset) fontsets))
          (let ((own-family
                 (or (plist-get latin-plist :family)
                     (and (eq category 'monospace)
                          (let ((df (face-attribute 'default :family
                                                    frame)))
                            (and (stringp df) df)))
                     'unspecified)))
            (set-face-attribute
             own-face frame
             :family own-family
             :weight (or (plist-get latin-plist :weight)
                         (if (memq style '(bold bold-italic))
                             'bold
                           'unspecified))
             :slant (or (plist-get latin-plist :slant)
                        (if (memq style '(italic bold-italic))
                            'italic
                          'unspecified))
             :width (or (plist-get latin-plist :width) 'unspecified)
             :foundry (or (plist-get latin-plist :foundry)
                          'unspecified)))
          (mbtype--set-owned-fontset
           frame own-face
           (or fontset
               (and (eq category 'monospace)
                    (stringp fallback-fontset)
                    fallback-fontset))
           fallback-fontset)
          (when-let* ((base-face
                       (and (eq category 'monospace)
                            (alist-get
                             style mbtype--baseline-style-faces))))
            (let* ((family-owned
                    (not (eq (mbtype--slot-status default-family)
                             'released)))
                   (mono-reg-spec
                    (alist-get '(monospace . regular) latin-specs
                               nil nil #'equal))
                   (mono-reg-family
                    (plist-get mono-reg-spec :family))
                   (mono-reg-foundry
                    (plist-get mono-reg-spec :foundry))
                   (attrs (and family-owned latin-plist))
                   (diff-family
                    (and attrs
                         (not (equal (plist-get attrs :family)
                                     mono-reg-family))
                         (plist-get attrs :family)))
                   (diff-foundry
                    (and attrs
                         (or diff-family
                             (not (equal (plist-get attrs :foundry)
                                         mono-reg-foundry)))
                         (plist-get attrs :foundry))))
              (set-face-attribute
               base-face frame
               :family (or diff-family 'unspecified)
               :weight (or (plist-get attrs :weight) 'unspecified)
               :slant (or (plist-get attrs :slant) 'unspecified)
               :width (or (plist-get attrs :width) 'unspecified)
               :foundry (or diff-foundry 'unspecified))
              (mbtype--set-owned-fontset
               frame base-face (and fontset-owned fontset)
               fallback-fontset))))))
    (setf (mbtype--state-fontsets state) (nreverse fontsets)
          (mbtype--state-latin-specs state) (nreverse latin-specs)
          (mbtype--state-rescales state) (nreverse rescales))))

(defun mbtype--ui-raw-baseline (frame state face attribute)
  "Return the unmapped baseline ATTRIBUTE of FACE on FRAME in STATE."
  (let ((slot (mbtype--ui-slot state face attribute)))
    (cond
     ((and slot (memq (mbtype--slot-status slot) '(observed owned)))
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
        (let* ((parents (mbtype--inherit-list
                         (mbtype--ui-raw-baseline frame state face
                                                  :inherit)))
               (seen (cons face visited)))
          (cl-some (lambda (parent)
                     (unless (rassq parent mbtype--category-faces)
                       (mbtype--ui-effective-baseline
                        frame state parent attr seen)))
                   parents))))))

(defun mbtype--ui-baseline-style (frame state face)
  "Return the style matching FACE's baseline on FRAME in STATE."
  (mbtype--style-from-attrs
   (mbtype--ui-effective-baseline frame state face :weight)
   (mbtype--ui-effective-baseline frame state face :slant)))

(defun mbtype--prepend-inherit (own-face baseline)
  "Return a `:inherit' value placing OWN-FACE ahead of BASELINE."
  (cond
   ((or (null baseline) (eq baseline 'unspecified)) own-face)
   ((symbolp baseline)
    (if (eq baseline own-face) own-face (list own-face baseline)))
   ((listp baseline)
    (cons own-face (remq own-face baseline)))
   (t own-face)))

(defun mbtype--all-ui-face-alist ()
  "Return combined user and adapter UI face category mappings."
  (append (and (mbtype--valid-face-alist-p mbtype-ui-face-alist)
               mbtype-ui-face-alist)
          (cl-loop for entry in mbtype--ui-face-sources
                   for var = (cdr entry)
                   for val = (and (boundp var) (symbol-value var))
                   when (mbtype--valid-face-alist-p val)
                   append val)))

(defun mbtype--reapply-ui-faces ()
  "Reapply UI face mappings on eligible managed frames."
  (when (and mbtype-mode (not mbtype--suspended))
    (maphash (lambda (frame state)
               (when (mbtype--frame-eligible-p frame)
                 (mbtype--apply-ui-faces frame state)))
             mbtype--frames)))

;;;###autoload
(defun mbtype-register-ui-faces (key variable)
  "Register adapter UI face mapping VARIABLE under symbol KEY.
VARIABLE must be a bound variable holding a valid (FACE . CATEGORY)
alist.  Reapply UI faces on managed frames when `mbtype-mode' is on."
  (unless (and (symbolp key) (not (booleanp key)))
    (user-error "UI face registration key must be a symbol"))
  (unless (and (symbolp variable) (not (booleanp variable))
               (boundp variable)
               (mbtype--valid-face-alist-p (symbol-value variable)))
    (user-error "Invalid UI face category mapping"))
  (let ((existing (assq key mbtype--ui-face-sources)))
    (if existing
        (setcdr existing variable)
      (setq mbtype--ui-face-sources
            (append mbtype--ui-face-sources
                    (list (cons key variable))))))
  (mbtype--reapply-ui-faces))

;;;###autoload
(defun mbtype-unregister-ui-faces (key)
  "Remove adapter UI face mapping registered under KEY.
Restore any still-owned attributes for removed faces on managed
frames."
  (when (assq key mbtype--ui-face-sources)
    (setq mbtype--ui-face-sources
          (assq-delete-all key mbtype--ui-face-sources))
    (mbtype--reapply-ui-faces)))

(defun mbtype--ui-inherits-non-mono-p (frame state face all
                                             &optional visited)
  "Return non-nil if FACE inherits a non-monospace face on FRAME.
Check STATE baselines against ALL configured UI mappings; VISITED
guards against cycles."
  (when (and (facep face) (not (memq face visited)))
    (let ((parents (mbtype--inherit-list
                    (mbtype--ui-raw-baseline frame state face
                                             :inherit)))
          (seen (cons face visited)))
      (cl-some (lambda (parent)
                 (let ((cat (alist-get parent all)))
                   (or (and cat (not (eq cat 'monospace)))
                       (mbtype--ui-inherits-non-mono-p
                        frame state parent all seen))))
               parents))))

(defun mbtype--desired-ui-faces (&optional all)
  "Return deduplicated defined (FACE . CATEGORY) pairs from ALL."
  (let (result seen)
    (dolist (entry (or all (mbtype--all-ui-face-alist)))
      (let ((face (car entry))
            (category (cdr entry)))
        (when (and (not (memq face mbtype--core-faces))
                   (not (memq face seen))
                   (facep face))
          (push face seen)
          (push (cons face category) result))))
    (nreverse result)))

(defun mbtype--apply-ui-face (frame state face category all)
  "Apply CATEGORY to UI FACE on FRAME using STATE and ALL mappings."
  (let* ((style (mbtype--ui-baseline-style frame state face))
         (key (cons category style))
         (own-face (mbtype-category-face category style))
         (latin-plist (alist-get key (mbtype--state-latin-specs state)
                                 nil nil #'equal))
         (own-fontset (alist-get key (mbtype--state-fontsets state)
                                 nil nil #'equal))
         (guard-mono
          (and (eq category 'monospace)
               (null latin-plist)
               (or (mbtype--ui-inherits-non-mono-p
                    frame state face all)
                   (alist-get '(serif . regular)
                              (mbtype--state-latin-specs state)
                              nil nil #'equal)
                   (alist-get '(serif . regular)
                              (mbtype--state-fontsets state)
                              nil nil #'equal)))))
    (if (not (or latin-plist own-fontset guard-mono))
        (mbtype--restore-ui-face frame state face)
      (let* ((base-inh (mbtype--ui-raw-baseline frame state face
                                                :inherit))
             (base-fam (mbtype--ui-raw-baseline frame state face
                                                :family))
             (base-fnd (mbtype--ui-raw-baseline frame state face
                                                :foundry))
             (lat-fam (plist-get latin-plist :family))
             (lat-fnd (plist-get latin-plist :foundry))
             (desired
              (list
               (cons :inherit
                     (mbtype--prepend-inherit own-face base-inh))
               (cons :family
                     (and lat-fam (not (eq base-fam 'unspecified))
                          lat-fam))
               (cons :foundry
                     (cond
                      ((and lat-fnd
                            (or (not (eq base-fam 'unspecified))
                                (not (eq base-fnd 'unspecified))))
                       lat-fnd)
                      ((and (or lat-fam
                                (and guard-mono
                                     (eq base-fam 'unspecified)))
                            (not (eq base-fnd 'unspecified)))
                       'unspecified))))))
        (dolist (attr '(:weight :slant :width))
          (let ((base (mbtype--ui-raw-baseline frame state face attr))
                (val (plist-get latin-plist attr)))
            (push (cons attr
                        (and val (not (eq base 'unspecified)) val))
                  desired)))
        (dolist (slot (gethash face (mbtype--state-ui-slots state)))
          (unless (eq (mbtype--slot-status slot) 'released)
            (if-let* ((value (alist-get (mbtype--slot-attribute slot)
                                        desired)))
                (mbtype--write-slot frame slot value)
              (mbtype--restore-slot frame slot))))))))

(defun mbtype--apply-ui-faces (frame state)
  "Reconcile configured UI and heading faces on FRAME using STATE."
  (let* ((all (mbtype--all-ui-face-alist))
         (desired (mbtype--desired-ui-faces all))
         (table (mbtype--state-ui-slots state))
         removed)
    ;; Detect external edits before restoring any removed UI faces.
    (mbtype--check-ui-slots frame state)
    (maphash (lambda (face _slots)
               (unless (assq face desired)
                 (push face removed)))
             table)
    (dolist (face removed)
      (mbtype--restore-ui-face frame state face)
      (remhash face table))
    (dolist (entry desired)
      (let ((face (car entry)))
        (unless (gethash face table)
          (mbtype--ensure-ui-slots state face)
          (mbtype--check-slot-list frame state
                                   (gethash face table)))))
    (dolist (entry desired)
      (mbtype--apply-ui-face frame state (car entry) (cdr entry)
                             all))))

(defun mbtype--apply-frame (frame)
  "Apply typography to eligible FRAME, preserving external edits."
  (let ((state (mbtype--frame-state frame)))
    (setf (mbtype--state-notices state) nil)
    (mbtype--check-ownership frame state)
    (condition-case error
        (let ((prepared (mbtype--prepare-frame frame state)))
          (dolist (plan (plist-get prepared :plans))
            (apply #'mbtype--update-core-face frame state plan))
          (mbtype--apply-categories frame state prepared)
          (mbtype--apply-ui-faces frame state))
      ((error quit)
       (mbtype--restore-frame frame state)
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
             (unless (mbtype--frame-eligible-p frame)
               (mbtype--restore-frame frame state)
               (remhash frame mbtype--frames)))
           mbtype--frames)
  (dolist (frame (frame-list))
    (when (mbtype--frame-eligible-p frame)
      (mbtype--apply-frame frame)))
  (mbtype--sync-rescales)
  (mbtype--refresh-prose-buffers)
  (let ((mbtype--suspended nil))
    (run-hooks 'mbtype-after-refresh-hook)))

;;;###autoload
(defun mbtype-refresh ()
  "Apply font configuration to eligible frames.
Keep externally changed attributes until the next mode enable cycle.
When the mode is disabled, do not change appearance."
  (interactive)
  (if (not mbtype-mode)
      (when (called-interactively-p 'interactive)
        (message "MBType mode is disabled"))
    (unless mbtype--suspended
      (mbtype--validate-options)
      (mbtype--refresh-frames))))

(defun mbtype--after-load (_file)
  "Apply newly defined UI faces on managed frames after library load."
  (when (and mbtype-mode (not mbtype--suspended))
    (when-let* ((desired (mbtype--desired-ui-faces)))
      (maphash
       (lambda (frame state)
         (let ((table (mbtype--state-ui-slots state)))
           (when (and (mbtype--frame-eligible-p frame)
                      (cl-some (lambda (entry)
                                 (not (gethash (car entry) table)))
                               desired))
             (condition-case error
                 (mbtype--apply-ui-faces frame state)
               (error
                (message "MBType: %s"
                         (error-message-string error)))))))
       mbtype--frames))))

(defun mbtype--new-frame (frame)
  "Set up FRAME without changing other frames."
  (when (and mbtype-mode (not mbtype--suspended)
             (mbtype--frame-eligible-p frame))
    (condition-case error
        (progn
          (mbtype--apply-frame frame)
          (mbtype--sync-rescales))
      (error
       (message "MBType: %s" (error-message-string error))))))

(defun mbtype--delete-frame (frame)
  "Forget restoration records for deleted FRAME."
  (remhash frame mbtype--frames)
  (mbtype--sync-rescales))

;;;###autoload
(defun mbtype-call-suspended (function &rest arguments)
  "Run FUNCTION with ARGUMENTS while MBType ownership is suspended.
Temporarily withdraw still-owned attributes, rescales, and global
remappings, invoke FUNCTION, then recapture fresh baselines and
reapply typography when `mbtype-mode' remains enabled."
  (if (or (not mbtype-mode) mbtype--suspended)
      (apply function arguments)
    (let ((mbtype--suspended t))
      (unwind-protect
          (progn
            (mbtype--remove-remappings)
            (maphash #'mbtype--restore-frame mbtype--frames)
            (mbtype--sync-rescales)
            (apply function arguments))
        (when mbtype-mode
          ;; Cleanup must not mask an error from the wrapped call.
          (condition-case error
              (progn
                (mbtype--install-remappings)
                (mbtype--refresh-frames))
            (error
             (message "MBType: %s"
                      (error-message-string error)))))))))

;;;###autoload
(defun mbtype-rebase ()
  "Recapture baselines and reapply MBType on managed frames.
Use this after external face updates that bypass `enable-theme'.
Unlike `mbtype-refresh', this clears previously released-slot state
so updated faces become fresh baselines."
  (interactive)
  (if (not mbtype-mode)
      (when (called-interactively-p 'interactive)
        (message "MBType mode is disabled"))
    (unless mbtype--suspended
      (mbtype--validate-options)
      (mbtype-call-suspended #'clrhash mbtype--frames))))

(defun mbtype--disable ()
  "Remove active typography and lifecycle registrations."
  (remove-hook 'after-load-functions #'mbtype--after-load)
  (remove-hook 'after-make-frame-functions #'mbtype--new-frame)
  (remove-hook 'delete-frame-functions #'mbtype--delete-frame)
  (advice-remove 'enable-theme #'mbtype-call-suspended)
  (advice-remove 'disable-theme #'mbtype-call-suspended)
  (advice-remove 'face-remap-add-relative
                 #'mbtype--detach-local-remappings)
  (advice-remove 'face-remap-set-base
                 #'mbtype--detach-local-remappings)
  (advice-remove 'face-remap-reset-base
                 #'mbtype--detach-local-remappings)
  (mbtype--remove-remappings)
  (let (failure)
    (maphash
     (lambda (frame state)
       (condition-case error
           (progn
             (mbtype--restore-frame frame state)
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
          (mbtype--validate-options)
          (advice-add 'face-remap-add-relative :before
                      #'mbtype--detach-local-remappings)
          (advice-add 'face-remap-set-base :before
                      #'mbtype--detach-local-remappings)
          (advice-add 'face-remap-reset-base :before
                      #'mbtype--detach-local-remappings)
          (mbtype--install-remappings)
          (mbtype--refresh-frames)
          (add-hook 'after-load-functions #'mbtype--after-load)
          (add-hook 'after-make-frame-functions
                    #'mbtype--new-frame 90)
          (add-hook 'delete-frame-functions #'mbtype--delete-frame)
          (advice-add 'enable-theme :around #'mbtype-call-suspended)
          (advice-add 'disable-theme :around #'mbtype-call-suspended))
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
  (mapc #'face-remap-remove-relative mbtype--prose-cookies)
  (setq mbtype--prose-cookies nil))

(defun mbtype--apply-prose ()
  "Install `mbtype-prose-mode' remappings in the current buffer."
  (mbtype--validate-prose-height)
  (mbtype--remove-prose)
  (setq mbtype--prose-cookies
        (list
         (if mbtype-prose-height
             (face-remap-add-relative
              'default 'mbtype-serif-face
              (list :height (float mbtype-prose-height)))
           (face-remap-add-relative 'default 'mbtype-serif-face))
         (face-remap-add-relative 'variable-pitch 'mbtype-serif-face)
         (face-remap-add-relative 'bold 'mbtype-serif-bold-face)
         (face-remap-add-relative 'italic 'mbtype-serif-italic-face)
         (face-remap-add-relative
          'bold-italic 'mbtype-serif-bold-italic-face)
         (face-remap-add-relative
          'fixed-pitch 'mbtype-monospace-face))))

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
   ((mbtype--plist-p faces)
    (mbtype--flatten-faces (plist-get faces :inherit)))
   ((and (consp faces) (keywordp (car faces))) nil)
   ((proper-list-p faces)
    (apply #'append (mapcar #'mbtype--flatten-faces faces)))))

(defun mbtype--expand-inherited-faces (faces frame &optional visited)
  "Return FACES and their transitively inherited parents on FRAME.
VISITED guards against inheritance cycles."
  (let (result)
    (dolist (face faces)
      (when (and (facep face) (not (memq face visited)))
        (push face visited)
        (push face result)
        (dolist (parent (mbtype--expand-inherited-faces
                         (mbtype--inherit-list
                          (face-attribute face :inherit frame nil))
                         frame visited))
          (unless (memq parent result)
            (push parent visited)
            (push parent result)))))
    (nreverse result)))

(defun mbtype--category-context (faces &optional frame)
  "Infer (CATEGORY . STYLE) active for FACES on FRAME."
  (let* ((frame (or frame (selected-frame)))
         (flat (mbtype--flatten-faces faces))
         (all (mbtype--expand-inherited-faces flat frame))
         (expanded
          (mbtype--expand-inherited-faces
           (apply #'append
                  (mapcar (lambda (face)
                            (let ((mapped
                                   (assq face face-remapping-alist)))
                              (if mapped
                                  (mbtype--flatten-faces (cdr mapped))
                                (list face))))
                          all))
           frame))
         (direct
          (cl-some (lambda (face)
                     (car (rassq face mbtype--category-faces)))
                   expanded)))
    (if direct
        direct
      (let* ((def-map
              (mbtype--expand-inherited-faces
               (mbtype--flatten-faces
                (cdr (assq 'default face-remapping-alist)))
               frame))
             (base-cat
              (or (cl-some (lambda (face)
                             (caar (rassq face
                                          mbtype--category-faces)))
                           def-map)
                  'monospace))
             (style
              (cond
               ((memq 'bold-italic all) 'bold-italic)
               ((and (memq 'bold all) (memq 'italic all))
                'bold-italic)
               ((memq 'italic all) 'italic)
               ((memq 'bold all) 'bold)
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

(defun mbtype--spec-family-match-p (family spec frame)
  "Return non-nil if observed FAMILY matches SPEC on FRAME.
Check both the configured family name and its resolved canonical
family alias on FRAME."
  (when-let* ((candidate (plist-get spec :family)))
    (or (string-equal-ignore-case family candidate)
        (when-let* ((resolved (and frame
                                   (mbtype--resolve-spec spec frame)))
                    (entity (plist-get resolved :entity))
                    (canonical (font-get entity :family)))
          (string-equal-ignore-case
           family (symbol-name canonical))))))

(defun mbtype--match-candidates (family candidates label frame)
  "Describe if FAMILY matches CANDIDATES for LABEL on FRAME."
  (when candidates
    (let ((index (cl-position
                  family candidates
                  :test (lambda (fam spec)
                          (mbtype--spec-family-match-p
                           fam spec frame)))))
      (cond
       ((eql index 0) (format "Matches %s primary" label))
       (index (format "Matches %s fallback %d" label index))))))

(defun mbtype--describe-match (family target category style
                                      character frame)
  "Describe how FAMILY matches TARGET for CHARACTER on FRAME.
CATEGORY and STYLE select the active role configuration."
  (cond
   ((eq target 'override)
    (when-let* ((entry (mbtype--character-override-entry character))
                (cands (mbtype--override-candidates (cdr entry))))
      (mbtype--match-candidates family cands "override" frame)))
   ((eq target 'shared)
    (when (proper-list-p mbtype-han-font-priority)
      (cl-some (lambda (language)
                 (when (memq language mbtype--cjk-languages)
                   (let* ((opts (mbtype--language-options
                                 category language))
                          (cands (mbtype--role-candidates
                                  (car opts) (cdr opts) style)))
                     (mbtype--match-candidates
                      family cands (mbtype--symbol-label language)
                      frame))))
               mbtype-han-font-priority)))
   ((memq target mbtype--cjk-languages)
    (let* ((opts (mbtype--language-options category target))
           (cands (mbtype--role-candidates
                   (car opts) (cdr opts) style)))
      (mbtype--match-candidates
       family cands (mbtype--symbol-label target) frame)))
   ((eq target 'symbols)
    (mbtype--match-candidates
     family
     (mbtype--role-candidates
      mbtype-symbols-font mbtype-symbols-fallbacks style)
     "Symbols" frame))
   ((eq target 'emoji)
    (mbtype--match-candidates
     family
     (mbtype--role-candidates
      mbtype-emoji-font mbtype-emoji-fallbacks style)
     "Emoji" frame))
   (t
    (mbtype--match-candidates
     family
     (mbtype--role-candidates (mbtype--latin-option category)
                              nil style)
     (mbtype--symbol-label category) frame))))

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
               (plist-get (mbtype--resolve-candidates
                           (mbtype--override-candidates
                            (cdr override))
                           frame "override")
                          :specs)))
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
                           family target category style
                           character frame)))
              (cond
               ((and (eq target 'shared)
                     (null mbtype-han-font-priority))
                (princ "Shared Han selection: native\n"))
               (match
                (princ (concat match "\n")))
               (t
                (princ
                 "Observed font: outside configured candidates\n")))))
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
        (let* ((label (mbtype--symbol-label language))
               (options (mbtype--language-options category language)))
          (princ (format "%s choice: %S; fallbacks: %S\n"
                         label (car options) (cdr options)))
          (when graphic
            (princ (format "Available %s candidates: %S\n"
                           label
                           (mbtype--format-specs
                            (alist-get language resolved)))))))
      (pcase-dolist
          (`(,label ,key ,choice ,fallbacks)
           (list (list "Symbols" 'symbols
                       mbtype-symbols-font mbtype-symbols-fallbacks)
                 (list "Emoji" 'emoji
                       mbtype-emoji-font mbtype-emoji-fallbacks)))
        (when choice
          (princ (format "%s choice: %S; fallbacks: %S\n"
                         label choice fallbacks))
          (when graphic
            (princ (format "Available %s candidates: %S\n"
                           label
                           (mbtype--format-specs
                            (alist-get key resolved)))))))
      (when override
        (princ (format "Character override: %S\n" override))
        (when graphic
          (princ (format "Available override candidates: %S\n"
                         (mbtype--format-specs override-res)))))
      (dolist (notice (and state (mbtype--state-notices state)))
        (princ (concat "\n" notice "\n"))))))

(provide 'mbtype)
;;; mbtype.el ends here

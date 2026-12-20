<!DOCTYPE html>
<html class="__AMGI_HTML_CLASS__" data-bs-theme="__AMGI_COLOR_SCHEME__">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
__AMGI_BASE_TAG__
<style>
    :root {
        color-scheme: __AMGI_COLOR_SCHEME__;
        --amgi-default-card-bg: __AMGI_DEFAULT_CARD_BG__;
        --amgi-default-card-fg: __AMGI_TEXT_COLOR__;
    }
    html, body {
        background: transparent;
        overflow-x: hidden;
        -webkit-text-size-adjust: 100%;
        text-size-adjust: 100%;
    }
    html:has(#qa[data-amgi-review-tap]) { cursor: pointer; }
    body {
        font-family: -apple-system, system-ui;
        font-size: 18px; line-height: 1.5;
        color: var(--amgi-default-card-fg); background: var(--amgi-default-card-bg);
        padding: 0 0 var(--amgi-body-padding-bottom, 16px);
        margin: 20px; min-height: calc(100vh - 40px); box-sizing: border-box; text-align: center;
        overflow-wrap: break-word;
        background-size: cover;
        background-repeat: no-repeat;
        background-position: top;
        background-attachment: fixed;
    }
    html.amgi-landscape-review body { margin-inline: 0 !important; }
    html.amgi-landscape-review #qa {
        width: calc(100% - var(--amgi-review-gutter-left) - var(--amgi-review-gutter-right));
        margin-left: var(--amgi-review-gutter-left);
        margin-right: var(--amgi-review-gutter-right);
    }
    body.amgi-centered { display: flex; align-items: center; justify-content: center; min-height: calc(100vh - 40px); }
    body.amgi-centered.amgi-anchored { display: flow-root; }
    body.amgi-centered.amgi-anchored #qa { margin-block-start: var(--amgi-card-anchor, 0px); }
    .card-frame {
        width: 100%; box-sizing: border-box;
        min-width: 0;
        padding-bottom: var(--amgi-card-padding-bottom, 0px);
    }
    /* Scroll wide equations without turning the whole card into a scroll container. */
    mjx-container[display="true"] {
        max-width: 100%;
        overflow-x: auto;
        overflow-y: hidden;
    }
    hr { border: none; border-top: 1px solid __AMGI_HR_COLOR__; margin: 16px 0; }
    ruby {
        ruby-position: over;
        line-height: normal;
    }
    ruby rt {
        font-size: 0.58em;
        line-height: 1;
    }
    img { max-width: 100%; max-height: 95vh; height: auto; border-radius: 8px; }
    li { text-align: start; }
    pre { text-align: left; }
    .sound-btn { display: inline-flex; align-items: center; justify-content: center; margin: 4px; }
    .sound-btn audio { display: none; }
    #typeans {
        width: 100%; box-sizing: border-box; line-height: 1.75;
        padding: 10px 12px; border-radius: 10px;
        border: 1px solid __AMGI_TYPE_BORDER_COLOR__; background: __AMGI_TYPE_BG_COLOR__;
        color: inherit; outline: none;
    }
    #typeans:focus {
        border-color: __AMGI_TYPE_FOCUS_BORDER__;
        box-shadow: 0 0 0 3px __AMGI_TYPE_FOCUS_SHADOW__;
    }
    code#typeans {
        display: inline-block; white-space: pre-wrap;
        font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
        font-size: 0.95em; line-height: 1.75; padding: 10px 12px;
        font-variant-ligatures: none;
        border-radius: 10px; background: __AMGI_TYPE_CODE_BG__;
    }
    .typeGood { background: #afa; color: black; }
    .typeBad { color: black; background: #faa; }
    .typeMissed { color: black; background: #ccc; }
    #typearrow { opacity: 0.7; }
    .replay-button {
        text-decoration: none; display: inline-flex; vertical-align: middle; margin: 3px;
    }
    .replay-btn {
        background: transparent; border: none; color: inherit; padding: 0;
        line-height: 0; cursor: pointer; display: inline-flex;
        align-items: center; justify-content: center;
        flex: 0 0 auto; min-width: 40px; min-height: 40px;
        box-shadow: none; outline: none;
        -webkit-tap-highlight-color: transparent; appearance: none;
    }
    .replay-btn:active { opacity: 0.7; }
    .replay-btn .amgi-inline-icon {
        width: 28px; height: 28px; display: block;
        max-width: none; max-height: none;
        margin: 0; padding: 0;
        border: 0 !important; border-radius: 0 !important;
        background: transparent !important; box-shadow: none !important;
        object-fit: contain;
    }
    video { max-width: 100%; height: auto; border-radius: 8px; margin: 8px 0; }
    .drawing { zoom: 50%; }
    .cloze:not([data-shape]) { display: inline !important; font-weight: 600; color: #1565c0; }
    .cloze-inactive:not([data-shape]),
    .cloze-highlight:not([data-shape]) { display: inline !important; }
    .cloze[data-shape], .cloze-inactive[data-shape], .cloze-highlight[data-shape] { display: none; }
    #image-occlusion-container { position: relative; display: inline-block; line-height: 0; }
    #image-occlusion-canvas {
        position: absolute; top: 0; left: 0;
        pointer-events: auto; cursor: pointer; border-radius: 8px;
    }
    .missing-media {
        display: inline-block; background: rgba(255,60,60,0.15);
        border: 1px dashed rgba(255,60,60,0.5); border-radius: 6px;
        padding: 6px 10px; margin: 4px; font-size: 13px;
        color: __AMGI_MISSING_MEDIA_COLOR__;
    }
    body.nightMode,
    body.night_mode,
    .nightMode.card,
    .night_mode.card,
    .nightMode .card,
    .night_mode .card {
        color: #f5f5f5;
        background-color: #111111;
    }
    .nightMode .latex, .night_mode .latex { filter: invert(100%); }
    .nightMode img.drawing, .night_mode img.drawing { filter: invert(1) hue-rotate(180deg); }
    .nightMode .cloze:not([data-shape]) { color: #8fb8ff; }
    .night_mode .cloze:not([data-shape]) { color: #8fb8ff; }
    .nightMode a, .nightMode a:visited, .nightMode a:active { color: #8fb8ff; }
    .night_mode a, .night_mode a:visited, .night_mode a:active { color: #8fb8ff; }
</style>
<style id="amgi-card-css"></style>
<style id="amgi-appearance-css">
    /* Always hide legacy template mobile appearance controls inside Amgi */
    #qa .note-oled-toggle,
    #qa .note-appearance-options,
    #qa .note-appearance-dismiss {
        display: none !important;
    }
    /* Generic note-type-independent OLED true-black surface */
    html.amgi-oled.amgi-oled,
    html.amgi-oled.amgi-oled body,
    html.amgi-oled.amgi-oled body.card,
    html.amgi-oled.amgi-oled .card {
        background-color: #000000 !important;
        background-image: none !important;
        --rem-base: #000000;
    }
    html.amgi-oled.amgi-oled #qa {
        background-color: transparent !important;
    }
    html.amgi-oled.amgi-oled .remnesis-card .remnesis-extra {
        background-color: transparent !important;
    }
    /* Generic note-type-independent Compact disclosure capsule */
    [data-amgi-compact-hidden="1"] {
        display: none !important;
    }
    button.amgi-compact-toggle {
        display: inline-flex;
        align-items: center;
        justify-content: center;
        gap: 6px;
        margin: 12px auto 6px;
        padding: 9px 18px;
        min-height: 34px;
        border-radius: 999px;
        border: 0;
        background: #F3F3F3;
        color: #3A3A3A;
        font: 600 15px/1 -apple-system, "SF Pro Text", system-ui, sans-serif;
        letter-spacing: -0.01em;
        cursor: pointer;
        -webkit-tap-highlight-color: transparent;
        transition: opacity 0.12s ease, background-color 0.12s ease;
    }
    button.amgi-compact-toggle:active {
        opacity: 0.6;
    }
    .nightMode button.amgi-compact-toggle,
    .night_mode button.amgi-compact-toggle,
    body.nightMode button.amgi-compact-toggle {
        background: #363636;
        color: #D6D6D6;
    }
    html.amgi-oled button.amgi-compact-toggle {
        background: #171717;
        color: #C9C9C9;
    }
</style>
<script>
// ── Globals ──────────────────────────────────────────────────────────
var PLAY_ICON_HTML = __AMGI_PLAY_ICON_LITERAL__;
var PAUSE_ICON_HTML = __AMGI_PAUSE_ICON_LITERAL__;
var MATHJAX_CONFIG_SCRIPT_URL = __AMGI_MATHJAX_CONFIG_URL__;
var MATHJAX_CORE_SCRIPT_URL = __AMGI_MATHJAX_CORE_URL__;
window.__amgiAudioPlaying = false;
window.onUpdateHook = [];
window.onShownHook = [];
window.__amgiUpdateQueue = Promise.resolve();
window.__amgiMathJaxLoadPromise = null;
var amgiPreloadTemplate = document.createElement('template');
var amgiPreloadDoc = document.implementation.createHTMLDocument('');
var amgiFontURLPattern = /url\s*\(\s*(["']?)(\S.*?)\1\s*\)/g;
var amgiCachedFonts = new Set();

// ── Card state ──────────────────────────────────────────────────────
window.__amgiCardState = {};

function amgiCardState() { return window.__amgiCardState || {}; }
function amgiAutoplayEnabled() { return !!(amgiCardState().autoplayEnabled); }
function amgiIsAnswerSide() { return !!(amgiCardState().isAnswerSide); }
function amgiReplayModeValue() { return amgiCardState().replayMode || 'question'; }
function amgiPrefetchHTMLValue() { return amgiCardState().prefetchHTML || ''; }

function amgiApplyCardState(state) {
    window.__amgiCardState = Object.assign({}, window.__amgiCardState || {}, state || {});
    var s = amgiCardState();
    var qa = document.getElementById('qa');
    document.body.className = s.bodyClass || document.body.className;
    // Preserve the reviewer's bottom inset even when template CSS resets body padding.
    document.body.style.setProperty('padding-bottom', (s.bodyPaddingBottom || 16) + 'px', 'important');
    document.body.classList.toggle('amgi-centered', !s.alignTop);
    if (qa) qa.style.setProperty('--amgi-card-padding-bottom', (s.cardPaddingBottom || 0) + 'px');
}

function amgiSetReviewGutters(left, right) {
    var root = document.documentElement;
    var landscape = left !== null && right !== null;
    root.classList.toggle('amgi-landscape-review', landscape);
    if (landscape) {
        root.style.setProperty('--amgi-review-gutter-left', left + 'px');
        root.style.setProperty('--amgi-review-gutter-right', right + 'px');
    } else {
        root.style.removeProperty('--amgi-review-gutter-left');
        root.style.removeProperty('--amgi-review-gutter-right');
    }
}

window.__amgiAppearance = { oled: false, compact: null };

function amgiEnsureAppearanceStyleLast() {
    var style = document.getElementById('amgi-appearance-css');
    if (style && style.parentNode === document.head && document.head.lastElementChild !== style) {
        document.head.appendChild(style);
    }
}

function amgiApplyOLED(oled) {
    var enabled = !!oled;
    document.documentElement.classList.toggle('amgi-oled', enabled);
    document.documentElement.classList.remove('anking-oled', 'remnesis-oled');
    amgiEnsureAppearanceStyleLast();
}

function amgiHasVisibleContent(el) {
    if (!el) return false;
    if ((el.textContent || '').trim().length > 0) return true;
    return Boolean(el.querySelector && el.querySelector('img, video, audio, svg, table, iframe, canvas, mjx-container'));
}

function amgiIsCompactBoilerplate(el) {
    if (!el || el.nodeType !== 1) return true;
    var tag = el.tagName;
    if (tag === 'SCRIPT' || tag === 'STYLE' || tag === 'LINK' || tag === 'BR' || tag === 'HR') return true;
    if (el.hidden || el.getAttribute('aria-hidden') === 'true') return true;
    if (el.matches && el.matches('.timer, #tags-container, .remnesis-tags, .remnesis-deck, .ankihub-view-note, #popup-container, .banner-ome, #one-by-one, [id="1by1-btns"], #pic, .hintBtn, .amgi-compact-toggle, .note-oled-toggle, .note-appearance-options, .note-appearance-dismiss')) {
        return true;
    }
    var style = window.getComputedStyle ? window.getComputedStyle(el) : null;
    if (style && style.display === 'none') return true;
    return !amgiHasVisibleContent(el);
}

function amgiCleanupCompact(qa) {
    if (!qa) return;
    qa.querySelectorAll('button.amgi-compact-toggle[data-amgi-compact-toggle="1"]').forEach(function(btn) {
        btn.remove();
    });
    qa.querySelectorAll('[data-amgi-compact-hidden="1"]').forEach(function(el) {
        el.removeAttribute('data-amgi-compact-hidden');
    });
    qa.querySelectorAll('.amgi-compact-wrap[data-amgi-compact-wrap="1"]').forEach(function(wrap) {
        while (wrap.firstChild) {
            wrap.parentNode.insertBefore(wrap.firstChild, wrap);
        }
        wrap.remove();
    });
    qa.querySelectorAll('.hintBtn[data-amgi-compact-hint="1"]').forEach(function(hint) {
        hint.removeAttribute('data-amgi-compact-hint');
        var btn = hint.querySelector('button');
        var panel = hint.querySelector('div');
        if (btn && panel && (panel.style.display === 'none' || panel.hidden)) {
            btn.click();
        }
    });
}

function amgiInsertCompactToggle(target, label) {
    if (!target || !target.parentNode) return;
    target.setAttribute('data-amgi-compact-hidden', '1');
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'amgi-compact-toggle';
    btn.setAttribute('data-amgi-compact-toggle', '1');
    btn.setAttribute('aria-expanded', 'false');
    btn.textContent = label || 'Extra';
    btn.addEventListener('click', function(event) {
        event.preventDefault();
        event.stopPropagation();
        var hidden = target.getAttribute('data-amgi-compact-hidden') === '1';
        if (hidden) {
            target.removeAttribute('data-amgi-compact-hidden');
            btn.setAttribute('aria-expanded', 'true');
        } else {
            target.setAttribute('data-amgi-compact-hidden', '1');
            btn.setAttribute('aria-expanded', 'false');
        }
    });
    target.parentNode.insertBefore(btn, target);
}

function amgiFindGenericCompactTarget(qa) {
    // Unwrap a single outer container (e.g., .card-frame) if present
    var container = qa;
    while (container) {
        var elementChildren = Array.from(container.children).filter(function(c) {
            return c.tagName !== 'SCRIPT' && c.tagName !== 'STYLE' && c.tagName !== 'LINK';
        });
        if (elementChildren.length === 1 && elementChildren[0].tagName === 'DIV' && !elementChildren[0].classList.contains('cloze')) {
            container = elementChildren[0];
        } else {
            break;
        }
    }

    var children = Array.from(container.children);
    var clozeNode = container.querySelector('.cloze, .cloze-inactive');

    // Cloze card: first non-boilerplate block after the block containing the cloze
    if (clozeNode) {
        var clozeBlock = clozeNode;
        while (clozeBlock && clozeBlock.parentNode !== container) {
            clozeBlock = clozeBlock.parentNode;
        }
        var clozeIdx = children.indexOf(clozeBlock);
        if (clozeIdx >= 0) {
            for (var i = clozeIdx + 1; i < children.length; i++) {
                if (!amgiIsCompactBoilerplate(children[i])) {
                    var lbl = children[i].classList.contains('mycomments') ? 'Comment' : 'Extra';
                    return { element: children[i], label: lbl };
                }
            }
        }
        // Built-in Cloze fallback: raw inline nodes after <hr> or <br> following the last cloze
        var allClozes = container.querySelectorAll('.cloze, .cloze-inactive');
        var lastCloze = allClozes.length ? allClozes[allClozes.length - 1] : null;
        if (lastCloze && lastCloze.parentNode === container) {
            var nodes = Array.from(container.childNodes);
            var startIdx = nodes.indexOf(lastCloze);
            var splitIdx = -1;
            for (var j = startIdx + 1; j < nodes.length; j++) {
                var n = nodes[j];
                if (n.nodeType === 1 && (n.tagName === 'BR' || n.tagName === 'HR')) {
                    splitIdx = j;
                    break;
                }
            }
            if (splitIdx >= 0) {
                var trailing = [];
                for (var k = splitIdx + 1; k < nodes.length; k++) {
                    var tn = nodes[k];
                    if (tn.nodeType === 1 && (tn.tagName === 'SCRIPT' || tn.tagName === 'STYLE')) continue;
                    if (tn.nodeType === 3 && !(tn.nodeValue || '').trim()) {
                        if (trailing.length) trailing.push(tn);
                        continue;
                    }
                    trailing.push(tn);
                }
                if (trailing.length > 0) {
                    var wrap = document.createElement('div');
                    wrap.className = 'amgi-compact-wrap';
                    wrap.setAttribute('data-amgi-compact-wrap', '1');
                    container.insertBefore(wrap, trailing[0]);
                    trailing.forEach(function(item) { wrap.appendChild(item); });
                    if (amgiHasVisibleContent(wrap)) {
                        return { element: wrap, label: 'Extra' };
                    }
                }
            }
        }
        return null;
    }

    // Non-cloze card with <hr id="answer">: protect the 1st block (the Answer) and collapse the 2nd block
    var answerHr = container.querySelector(':scope > hr#answer') || container.querySelector('hr#answer');
    if (answerHr && answerHr.parentNode === container) {
        var hrIdx = children.indexOf(answerHr);
        var visibleAfter = [];
        for (var a = hrIdx + 1; a < children.length; a++) {
            if (!amgiIsCompactBoilerplate(children[a])) visibleAfter.push(children[a]);
        }
        if (visibleAfter.length >= 2) {
            return { element: visibleAfter[1], label: 'Extra' };
        }
        return null;
    }

    // Non-cloze card with plain <hr> (e.g., Sketchy where Q+A are above <hr> and Extra is below)
    var firstHr = container.querySelector(':scope > hr');
    if (firstHr) {
        var plainIdx = children.indexOf(firstHr);
        for (var p = plainIdx + 1; p < children.length; p++) {
            if (!amgiIsCompactBoilerplate(children[p])) {
                return { element: children[p], label: 'Extra' };
            }
        }
    }
    return null;
}

function amgiIsCompactChromeToKeepOutside(el) {
    if (!el || el.nodeType !== 1) return false;
    var tag = el.tagName;
    if (tag === 'SCRIPT' || tag === 'STYLE' || tag === 'LINK') return true;
    if (el.matches && el.matches('.timer, #tags-container, .remnesis-tags, .remnesis-deck, #popup-container, .note-oled-toggle, .note-appearance-options, .note-appearance-dismiss')) {
        return true;
    }
    return false;
}

function amgiWrapClozeExtras(qa) {
    var allClozes = qa.querySelectorAll('.cloze, .cloze-inactive');
    if (!allClozes.length) return false;

    // Unwrap single-child outer containers (e.g., .card-frame, .remnesis-card)
    var container = qa;
    while (container) {
        var elementChildren = Array.from(container.children).filter(function(c) {
            return c.tagName !== 'SCRIPT' && c.tagName !== 'STYLE' && c.tagName !== 'LINK';
        });
        var hasLooseText = Array.from(container.childNodes).some(function(n) {
            return n.nodeType === 3 && (n.nodeValue || '').trim().length > 0;
        });
        if (!hasLooseText && elementChildren.length === 1 && elementChildren[0].tagName === 'DIV' && !elementChildren[0].classList.contains('cloze')) {
            container = elementChildren[0];
        } else {
            break;
        }
    }

    var lastCloze = allClozes[allClozes.length - 1];
    var nodes = Array.from(container.childNodes);
    var startIdx = -1;

    if (lastCloze.parentNode === container) {
        // Inline cloze directly inside container: split after first HR or BR following last cloze
        var clozeNodeIdx = nodes.indexOf(lastCloze);
        for (var j = clozeNodeIdx + 1; j < nodes.length; j++) {
            var n = nodes[j];
            if (n.nodeType === 1 && (n.tagName === 'HR' || n.tagName === 'BR')) {
                startIdx = j + 1;
                break;
            }
        }
    } else {
        // Block-level cloze container (e.g., AnKing #text or Remnesis .remnesis-text)
        var clozeBlock = lastCloze;
        while (clozeBlock && clozeBlock.parentNode !== container) {
            clozeBlock = clozeBlock.parentNode;
        }
        if (clozeBlock && clozeBlock.parentNode === container) {
            startIdx = nodes.indexOf(clozeBlock) + 1;
        }
    }

    if (startIdx < 0 || startIdx >= nodes.length) return false;

    // Leave leading whitespace, BR, and divider HR visible above the Extra capsule
    while (startIdx < nodes.length) {
        var cur = nodes[startIdx];
        if (cur.nodeType === 8) { startIdx++; continue; }
        if (cur.nodeType === 3 && !(cur.nodeValue || '').trim()) { startIdx++; continue; }
        if (cur.nodeType === 1 && (cur.tagName === 'HR' || cur.tagName === 'BR' || (cur.matches && cur.matches('.remnesis-divider')))) {
            startIdx++;
            continue;
        }
        break;
    }

    var trailing = [];
    var hasAnyVisible = false;
    for (var k = startIdx; k < nodes.length; k++) {
        var tn = nodes[k];
        if (tn.nodeType === 8) continue;
        if (tn.nodeType === 1 && amgiIsCompactChromeToKeepOutside(tn)) continue;
        if (tn.nodeType === 3 && !(tn.nodeValue || '').trim()) {
            if (trailing.length) trailing.push(tn);
            continue;
        }
        trailing.push(tn);
        if (tn.nodeType === 3 && (tn.nodeValue || '').trim()) {
            hasAnyVisible = true;
        } else if (tn.nodeType === 1) {
            var st = window.getComputedStyle ? window.getComputedStyle(tn) : null;
            if (!tn.hidden && (!st || st.display !== 'none')) {
                if (amgiHasVisibleContent(tn) || (tn.querySelector && tn.querySelector('button, .hintBtn, .button-general, #extra, #remnesis-extra'))) {
                    hasAnyVisible = true;
                }
            }
        }
    }

    if (!trailing.length || !hasAnyVisible) return false;

    var wrap = document.createElement('div');
    wrap.className = 'amgi-compact-wrap';
    wrap.setAttribute('data-amgi-compact-wrap', '1');
    container.insertBefore(wrap, trailing[0]);
    trailing.forEach(function(item) { wrap.appendChild(item); });
    amgiInsertCompactToggle(wrap, 'Extra');
    return true;
}

function amgiApplyCompact(qa, isAnswerSide, compact) {
    if (!qa) return;
    amgiCleanupCompact(qa);
    if (!isAnswerSide || compact !== true) return;

    // Cloze cards (AnKingOverhaul, Remnesis, built-in Cloze, etc.):
    // Group everything after the front/cloze block under one centered Extra capsule
    // while keeping each child's native open or folded state and scripts intact.
    if (qa.querySelector('.cloze, .cloze-inactive')) {
        amgiWrapClozeExtras(qa);
        return;
    }

    // Non-cloze cards: auto-expanded first .hintBtn fallback
    var hints = Array.from(qa.querySelectorAll('.hintBtn'));
    for (var h = 0; h < hints.length; h++) {
        var hint = hints[h];
        var hintBtn = hint.querySelector('button');
        var hintPanel = hint.querySelector('div');
        if (!hintBtn || !hintPanel) continue;
        var panelStyle = window.getComputedStyle ? window.getComputedStyle(hintPanel) : null;
        var isExpanded = !hintPanel.hidden && (!panelStyle || panelStyle.display !== 'none') && amgiHasVisibleContent(hintPanel);
        if (isExpanded) {
            hint.setAttribute('data-amgi-compact-hint', '1');
            hintBtn.click();
            return;
        }
    }

    // Non-cloze structural fallback (3-field Basic, Sketchy, etc.)
    var match = amgiFindGenericCompactTarget(qa);
    if (match && match.element) {
        amgiInsertCompactToggle(match.element, match.label);
    }
}

// The render and appearance that OLED and Compact were last applied to.
var amgiAppliedAppearanceKey = null;
function amgiAppearanceKey(token, isAnswerSide) {
    var a = window.__amgiAppearance;
    return [token || '', !!isAnswerSide, !!a.oled, a.compact].join('|');
}

function amgiSetAppearance(oled, compact) {
    var normalizedCompact = typeof compact === 'boolean' ? compact : null;
    window.__amgiAppearance = { oled: !!oled, compact: normalizedCompact };
    var qaNode = document.getElementById('qa');
    var key = amgiAppearanceKey(qaNode ? qaNode.dataset.amgiReviewTap : '', amgiIsAnswerSide());
    // Swift re-sends the appearance once each card reports ready. When the
    // render already has it, re-running Compact removed and re-inserted the
    // Extra toggle (and clicked hint buttons twice) after the card was visible.
    if (key === amgiAppliedAppearanceKey) return;
    try {
        amgiApplyOLED(window.__amgiAppearance.oled);
        var qa = document.getElementById('qa');
        if (qa) {
            amgiApplyCompact(qa, amgiIsAnswerSide(), window.__amgiAppearance.compact);
        }
    } catch (e) {
        console.error('amgiSetAppearance failed', e);
    }
    amgiAppliedAppearanceKey = key;
    amgiReportCardTheme();
}

function amgiSetCardCSS(cssText) {
    var style = document.getElementById('amgi-card-css');
    if (!style) return;
    var next = cssText || '';
    if (style.textContent === next) return;
    style.textContent = next;
}

// ── Resource preloading ──────────────────────────────────────────────
function amgiLoadPreloadResource(element) {
    return new Promise(function(resolve) {
        function finish() { resolve(); if (element.parentNode) element.parentNode.removeChild(element); }
        element.addEventListener('load', finish);
        element.addEventListener('error', finish);
        document.head.appendChild(element);
    });
}
function amgiCreatePreloadLink(href, asType) {
    var link = document.createElement('link');
    link.rel = 'preload'; link.href = href; link.as = asType;
    if (asType === 'font') link.crossOrigin = '';
    return link;
}
function amgiPreloadImage(img) {
    if (!img.getAttribute('decoding')) img.decoding = 'async';
    return img.complete ? Promise.resolve() : new Promise(function(resolve) {
        img.addEventListener('load', function() { resolve(); });
        img.addEventListener('error', function() { resolve(); });
    });
}
function amgiPreloadImages(fragment) {
    return Array.from(fragment.querySelectorAll('img[src]')).map(function(existing) {
        try {
            var img = new Image();
            img.src = new URL(existing.getAttribute('src') || '', document.baseURI).toString();
            return amgiPreloadImage(img);
        } catch(e) { return Promise.resolve(); }
    });
}
function amgiAllImagesLoaded() {
    return Promise.all(Array.from(document.getElementsByTagName('img')).map(amgiPreloadImage));
}
function amgiPreloadStyleSheets(fragment) {
    return Array.from(fragment.querySelectorAll('style, link')).filter(function(css) {
        return (css.tagName === 'STYLE' && (css.innerHTML || '').includes('@import'))
            || (css.tagName === 'LINK' && css.rel === 'stylesheet');
    }).map(function(css) { css.media = 'print'; return amgiLoadPreloadResource(css); });
}
function amgiExtractFontURLs(style) {
    amgiPreloadDoc.head.innerHTML = '';
    amgiPreloadDoc.head.appendChild(style);
    var urls = [];
    try {
        if (style.sheet) {
            Array.from(style.sheet.cssRules || []).forEach(function(rule) {
                if (typeof CSSFontFaceRule !== 'undefined' && rule instanceof CSSFontFaceRule) {
                    var src = rule.style.getPropertyValue('src');
                    var matches = src.matchAll(amgiFontURLPattern);
                    for (var m of matches) { if (m[2]) urls.push(m[2]); }
                }
            });
        }
    } catch(e) {}
    return urls;
}
function amgiPreloadFonts(fragment) {
    var fontURLs = [];
    Array.from(fragment.querySelectorAll('style')).forEach(function(s) {
        fontURLs.push.apply(fontURLs, amgiExtractFontURLs(s));
    });
    return fontURLs.filter(function(url) {
        if (!url || amgiCachedFonts.has(url)) return false;
        amgiCachedFonts.add(url);
        return true;
    }).map(function(url) { return amgiLoadPreloadResource(amgiCreatePreloadLink(url, 'font')); });
}
async function amgiPreloadResources(html) {
    try {
        amgiPreloadTemplate.innerHTML = html || '';
        var fragment = amgiPreloadTemplate.content;
        var styleSheets = amgiPreloadStyleSheets(fragment.cloneNode(true));
        var images = amgiPreloadImages(fragment.cloneNode(true));
        var fonts = amgiPreloadFonts(fragment.cloneNode(true));
        var timeout = fonts.length ? 800 : styleSheets.length ? 500 : images.length ? 200 : 0;
        if (!timeout) return;
        await Promise.race([
            Promise.all(styleSheets.concat(images, fonts)),
            new Promise(function(resolve) { window.setTimeout(resolve, timeout); })
        ]);
    } catch(e) { console.error('Preload failed', e); }
}

// ===== MathJax loader =====
function amgiTrimMathJaxText(text) {
    return (text || '')
        .replace(/<br[ ]*\/?>/gi, '\n')
        .replace(/^\n*/, '')
        .replace(/\n*$/, '');
}

function amgiNormalizeMathJaxMarkup(html) {
    return (html || '').replace(
        /<anki-mathjax(?:[^>]*?block="(.*?)")?[^>]*?>([\s\S]*?)<\/anki-mathjax>/gi,
        function(_match, block, text) {
            var trimmed = amgiTrimMathJaxText(text);
            return (typeof block === 'string' && block !== 'false')
                ? '\\[' + trimmed + '\\]'
                : '\\(' + trimmed + '\\)';
        }
    );
}

function amgiContainsMathJaxMarkup(html) {
    var source = html || '';
    return source.includes('\\(') || source.includes('\\[');
}

function amgiLoadMathJaxScript(kind, src) {
    return new Promise(function(resolve) {
        var existing = document.querySelector('script[data-amgi-mathjax="' + kind + '"]');
        if (existing) {
            if (existing.dataset.amgiLoaded === '1') {
                resolve();
                return;
            }
            existing.addEventListener('load', function() {
                existing.dataset.amgiLoaded = '1';
                resolve();
            }, { once: true });
            existing.addEventListener('error', function() {
                resolve();
            }, { once: true });
            return;
        }

        var script = document.createElement('script');
        script.src = src;
        script.async = false;
        script.setAttribute('data-amgi-mathjax', kind);
        script.addEventListener('load', function() {
            script.dataset.amgiLoaded = '1';
            resolve();
        }, { once: true });
        script.addEventListener('error', function() {
            resolve();
        }, { once: true });
        document.head.appendChild(script);
    });
}

async function amgiWaitForMathJax(timeout) {
    var deadline = Date.now() + (timeout || 0);
    while (Date.now() <= deadline) {
        var mathJax = window.MathJax;
        if (mathJax
            && mathJax.startup
            && mathJax.startup.promise
            && typeof mathJax.typesetPromise === 'function') {
            try {
                await mathJax.startup.promise;
            } catch (error) {
                console.error('MathJax startup failed', error);
                return null;
            }
            return mathJax;
        }
        await new Promise(function(resolve) { window.setTimeout(resolve, 25); });
    }
    return null;
}

async function amgiEnsureMathJaxReady(timeout) {
    var readyMathJax = await amgiWaitForMathJax(0);
    if (readyMathJax) {
        return readyMathJax;
    }

    if (!window.__amgiMathJaxLoadPromise) {
        window.__amgiMathJaxLoadPromise = (async function() {
            await amgiLoadMathJaxScript('config', MATHJAX_CONFIG_SCRIPT_URL);
            await amgiLoadMathJaxScript('core', MATHJAX_CORE_SCRIPT_URL);
            return await amgiWaitForMathJax(timeout || 1500);
        })().catch(function(error) {
            console.error('MathJax load failed', error);
            window.__amgiMathJaxLoadPromise = null;
            return null;
        });
    }

    return await window.__amgiMathJaxLoadPromise;
}

// ── Hooks ────────────────────────────────────────────────────────────
function amgiRunHooks(hooks) {
    if (!Array.isArray(hooks)) return Promise.resolve([]);
    var promises = [];
    hooks.forEach(function(hook) {
        try { if (typeof hook === 'function') promises.push(hook()); }
        catch(e) { console.error('Hook failed', e); }
    });
    return Promise.allSettled(promises);
}

// ===== Theme color =====
// Read the visible card/template background first. Do not add an
// isDarkMode-only DOM background fallback before this function runs,
// or the reported chrome color will come from the wrapper instead of
// the card template itself.
function amgiResolveCardBackground() {
    var candidates = [
        document.body,
        document.documentElement,
        document.querySelector('.card'),
        document.getElementById('qa'),
    ];
    for (var i = 0; i < candidates.length; i++) {
        var el = candidates[i];
        if (!el) continue;
        var bg = window.getComputedStyle(el).backgroundColor;
        if (bg && bg !== 'transparent' && bg !== 'rgba(0, 0, 0, 0)') {
            return bg;
        }
    }
    return window.getComputedStyle(document.body).backgroundColor || 'rgba(0, 0, 0, 0)';
}

function amgiParseCssColor(color) {
    if (!color) return null;
    var rgba = color.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?\)/i);
    if (!rgba) return null;
    return {
        r: parseInt(rgba[1], 10) || 0,
        g: parseInt(rgba[2], 10) || 0,
        b: parseInt(rgba[3], 10) || 0,
        a: rgba[4] == null ? 1 : (parseFloat(rgba[4]) || 0),
    };
}

function amgiReportCardTheme() {
    try {
        var bg = amgiResolveCardBackground();
        var parsed = amgiParseCssColor(bg);
        // Transparent cards have no explicit surface color to sample, so
        // keep the toolbar scheme aligned with the current page theme.
        var isDark = document.documentElement.getAttribute('data-bs-theme') === 'dark';
        if (parsed && parsed.a > 0) {
            var r = parsed.r || 0;
            var g = parsed.g || 0;
            var b = parsed.b || 0;
            var luminance = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
            isDark = luminance < 0.55;
        }
        window.webkit.messageHandlers.amgiCardTheme.postMessage({
            backgroundColor: bg,
            isDark: isDark,
            renderedCardToken: document.getElementById("qa")?.dataset.amgiReviewTap || "",
        });
    } catch(e) {
        console.error('Theme report failed', e);
    }
}

function amgiScheduleCardThemeReport() {
    amgiReportCardTheme();
    window.requestAnimationFrame(function() {
        amgiReportCardTheme();
    });
    window.setTimeout(function() {
        amgiReportCardTheme();
    }, 120);
    amgiAllImagesLoaded().then(function() {
        window.requestAnimationFrame(function() {
            amgiReportCardTheme();
        });
    });
}

// ── Script re-execution (mirrors upstream replaceScript) ─────────────
function amgiReplaceScript(oldScript) {
    return new Promise(function(resolve) {
        var newScript = document.createElement('script');
        var mustWaitForNetwork = !!oldScript.getAttribute('src');
        oldScript.getAttributeNames().forEach(function(name) {
            if (name === 'type' || name === 'data-amgi-card-script') return;
            var v = oldScript.getAttribute(name);
            if (v !== null) newScript.setAttribute(name, v);
        });
        newScript.addEventListener('load', function() { resolve(); });
        newScript.addEventListener('error', function() { resolve(); });
        newScript.appendChild(document.createTextNode(oldScript.textContent || ''));
        oldScript.replaceWith(newScript);
        if (!mustWaitForNetwork) resolve();
    });
}
function amgiClearDynamicHeadResources() {
    document.head.querySelectorAll('[data-amgi-card-head-resource="1"]').forEach(function(node) {
        node.remove();
    });
}
// The stylesheets currently hoisted into <head>, as one comparable string.
var amgiHoistedHeadSignature = null;
function amgiHoistDynamicHeadResources(element) {
    var resources = Array.from(element.querySelectorAll('style, link[rel~="stylesheet"]'));
    var signature = resources.map(function(resource) { return resource.outerHTML; }).join('\u0000');
    // The answer side and the next card of the same note type usually carry
    // the same stylesheets. Replacing identical sheets made WebKit reparse
    // them and restyle the whole page on every flip, so keep them in place.
    if (signature === amgiHoistedHeadSignature
        && (resources.length === 0 || document.head.querySelector('[data-amgi-card-head-resource="1"]'))) {
        resources.forEach(function(resource) { resource.remove(); });
        amgiEnsureAppearanceStyleLast();
        return;
    }
    amgiClearDynamicHeadResources();
    resources.forEach(function(resource) {
        var clone = resource.cloneNode(true);
        clone.setAttribute('data-amgi-card-head-resource', '1');
        document.head.appendChild(clone);
        resource.remove();
    });
    amgiHoistedHeadSignature = signature;
    amgiEnsureAppearanceStyleLast();
}
async function amgiSetInnerHTML(element, html) {
    // Pause & drain video elements first (mirrors upstream setInnerHTML)
    Array.from(element.getElementsByTagName('video')).forEach(function(v) {
        v.pause();
        while (v.firstChild) v.removeChild(v.firstChild);
        v.load();
    });
    element.innerHTML = html;
    amgiHoistDynamicHeadResources(element);
    for (var script of Array.from(element.getElementsByTagName('script'))) {
        await amgiReplaceScript(script);
    }
}

// ===== Audio replay =====
function setAudioButtonState(btn, state) {
    if (!btn) return;
    btn.innerHTML = state === 'pause' ? PAUSE_ICON_HTML : PLAY_ICON_HTML;
}
function notifyAudioState(isPlaying) {
    window.__amgiAudioPlaying = !!isPlaying;
    try { window.webkit.messageHandlers.amgiAudioState.postMessage(window.__amgiAudioPlaying); } catch(e) {}
}
function amgiStopTts() {
    try { window.webkit.messageHandlers.amgiStopTts.postMessage(null); } catch(e) {}
}
window.amgiStopTts = amgiStopTts;
// Shared hidden queue player. WKWebView's per-element <audio>.play() loses
// the autoplay chain when fields embed multiple [sound:] tags; routing the
// whole queue through one element keeps autoplay stable across iOS.
function amgiQueuePlayer() {
    var player = document.getElementById('amgi-audio-queue-player');
    if (player) return player;
    player = document.createElement('audio');
    player.id = 'amgi-audio-queue-player';
    player.preload = 'auto';
    player.style.display = 'none';
    document.body.appendChild(player);
    return player;
}
// Exclude the internal queue player from "template-managed media" detection
// so its presence on the page doesn't make us skip autoplay.
function amgiHasTemplateManagedMedia() {
    return document.querySelector('audio:not(.anki-sound-audio):not(#amgi-audio-queue-player), video') !== null;
}
var amgiReplayGeneration = 0;
var amgiPendingTts = null;
function stopAllSystemAudio() {
    amgiReplayGeneration++;
    amgiPendingTts = null;
    amgiStopTts();
    document.querySelectorAll('.tts-btn').forEach(function(btn) { setAudioButtonState(btn, 'play'); });
    document.querySelectorAll('.anki-sound-audio').forEach(function(a) {
        if (!a.paused) a.pause();
        a.currentTime = 0;
        setAudioButtonState(a.nextElementSibling, 'play');
        a.onended = null;
    });
    var queuePlayer = document.getElementById('amgi-audio-queue-player');
    if (queuePlayer) {
        queuePlayer.pause();
        queuePlayer.currentTime = 0;
        queuePlayer.onended = null;
        queuePlayer.onerror = null;
        queuePlayer.removeAttribute('src');
        queuePlayer.load();
    }
    notifyAudioState(false);
}
window.amgiStopAllAudio = stopAllSystemAudio;
function amgiReplayItems() {
    return Array.from(document.querySelectorAll('.anki-sound-audio, .tts-btn'));
}
function amgiReplayKey(item) {
    return item.matches('.tts-btn')
        ? JSON.stringify(['tts', item.dataset.ttsText, item.dataset.ttsLang, item.dataset.ttsVoices, item.dataset.ttsSpeed])
        : item.getAttribute('src') || '';
}
function collectAudioQueue(mode) {
    var all = amgiReplayItems();
    if (mode === 'question' || mode === 'answerWithQuestion') return all;
    // answerOnly: exclude audio already played on the question side. Handles
    // back-template audio fields placed before <hr id=answer> (e.g. {{发音}}
    // between {{FrontSide}} and the marker) which the pure DOM-position
    // filter would otherwise miss.
    var questionSrcs = window.__amgiQuestionAudioSrcs;
    if (questionSrcs && questionSrcs.size > 0) {
        var newAudio = all.filter(function(a) {
            var src = amgiReplayKey(a);
            return src && !questionSrcs.has(src);
        });
        return newAudio.length > 0 ? newAudio : all;
    }
    // Fallback when question srcs aren't recorded yet.
    var marker = document.getElementById('answer');
    if (!marker) return all;
    var after = all.filter(function(a) {
        return !!(marker.compareDocumentPosition(a) & Node.DOCUMENT_POSITION_FOLLOWING);
    });
    return after.length > 0 ? after : all;
}
function splitAudioQueue() {
    var all = amgiReplayItems();
    var marker = document.getElementById('answer');
    if (!marker) return { question: all, answer: all };
    var answer = all.filter(function(a) {
        return !!(marker.compareDocumentPosition(a) & Node.DOCUMENT_POSITION_FOLLOWING);
    });
    var question = all.filter(function(a) {
        return !(marker.compareDocumentPosition(a) & Node.DOCUMENT_POSITION_FOLLOWING);
    });
    return {
        question: question.length ? question : all,
        answer: answer.length ? answer : all
    };
}
function amgiStartTts(btn, requestID, finished) {
    amgiPendingTts = { requestID: requestID, finished: finished, btn: btn };
    // The native delegate reports speech state; keep the web replay state in sync.
    window.__amgiAudioPlaying = true;
    try {
        window.webkit.messageHandlers.amgiSpeakTts.postMessage({
            text: btn.dataset.ttsText || '',
            lang: btn.dataset.ttsLang || '',
            voices: btn.dataset.ttsVoices || '',
            speed: btn.dataset.ttsSpeed || '',
            requestID: requestID
        });
    } catch(e) { amgiPendingTts = null; finished(); }
}
function replaySequential(queue) {
    stopAllSystemAudio();
    if (!queue || !queue.length) return;
    var idx = 0;
    var currentBtn = null;
    var player = amgiQueuePlayer();
    var generation = amgiReplayGeneration;
    function clearCurrentButton() {
        if (!currentBtn) return;
        setAudioButtonState(currentBtn, 'play');
        currentBtn = null;
    }
    function playNext() {
        if (generation !== amgiReplayGeneration) return;
        clearCurrentButton();
        if (idx >= queue.length) { notifyAudioState(false); return; }
        var audio = queue[idx];
        var index = idx;
        function finished() {
            if (generation !== amgiReplayGeneration || idx !== index) return;
            idx++;
            playNext();
        }
        if (audio.matches('.tts-btn')) {
            if (!(audio.dataset.ttsText || '').trim()) { finished(); return; }
            currentBtn = audio;
            setAudioButtonState(currentBtn, 'pause');
            amgiStartTts(audio, generation + ':' + idx, finished);
            return;
        }
        var src = audio.currentSrc || audio.src;
        if (!src) { finished(); return; }
        currentBtn = audio.nextElementSibling;
        setAudioButtonState(currentBtn, 'pause');
        notifyAudioState(true);
        player.onended = finished;
        player.onerror = finished;
        player.src = src;
        player.currentTime = 0;
        player.play().catch(finished);
    }
    playNext();
}
window.amgiTtsFinished = function(requestID) {
    if (!amgiPendingTts || amgiPendingTts.requestID !== requestID) return false;
    var finished = amgiPendingTts.finished;
    amgiPendingTts = null;
    finished();
    return true;
};
function amgiReplayAll(mode) {
    if (amgiHasTemplateManagedMedia()) return;
    replaySequential(collectAudioQueue(mode));
}
window.amgiReplayAll = amgiReplayAll;
function amgiPlayAudioElement(audio) {
    if (!audio) return false;
    if (audio.matches('.tts-btn')) return amgiSpeakTts(audio);
    var btn = audio.nextElementSibling;
    // Toggle: if this element is currently playing, pause it and flip icon.
    // Diverges from fork's replay-only behavior so the pause icon is functional.
    if (!audio.paused) {
        audio.pause();
        setAudioButtonState(btn, 'play');
        notifyAudioState(false);
        return false;
    }
    stopAllSystemAudio(); notifyAudioState(true);
    audio.currentTime = 0;
    audio.play().catch(function() { setAudioButtonState(btn, 'play'); notifyAudioState(false); });
    setAudioButtonState(btn, 'pause');
    audio.onended = function() { setAudioButtonState(btn, 'play'); notifyAudioState(false); };
    return false;
}
function playSound(btn) { return amgiPlayAudioElement(btn ? btn.previousElementSibling : null); }
window.playSound = playSound; globalThis.playSound = playSound;

// ── pycmd (compat shim) ──────────────────────────────────────────────
function pycmd(command) {
    if (!command || typeof command !== 'string') return false;
    if (command === 'replay') { amgiReplayAll(amgiReplayModeValue()); return false; }
    // Anki's reviewer reveals the answer with pycmd('ans'); card templates that
    // drive their own answer flow rely on it. Forward to the native session.
    if (command === 'ans' || command === 'showans') {
        try { window.webkit.messageHandlers.amgiShowAnswer.postMessage(''); } catch(e) {}
        return false;
    }
    if (command.startsWith('play:')) {
        var parts = command.split(':');
        var side = parts[1];
        var index = parseInt(parts[2] || '0', 10);
        if (Number.isNaN(index) || index < 0) return false;
        var queues = splitAudioQueue();
        return amgiPlayAudioElement((side === 'a' ? queues.answer : queues.question)[index]);
    }
    return false;
}
globalThis.pycmd = pycmd; window.pycmd = pycmd;

// ===== TTS =====
function amgiSpeakTts(btn) {
    if (!btn) return false;
    if (amgiPendingTts && amgiPendingTts.btn === btn) { stopAllSystemAudio(); return false; }
    replaySequential([btn]);
    return false;
}
window.amgiSpeakTts = amgiSpeakTts; globalThis.amgiSpeakTts = amgiSpeakTts;

// ===== Typed-answer reader =====
function amgiGetTypedAnswer() {
    var input = document.getElementById('typeans');
    return input ? input.value : null;
}
window.amgiGetTypedAnswer = amgiGetTypedAnswer;
window.getTypedAnswer = amgiGetTypedAnswer;
globalThis.getTypedAnswer = amgiGetTypedAnswer;
function amgiSubmitTypedAnswer() {
    try { window.webkit.messageHandlers.amgiSubmitTypedAnswer.postMessage(amgiGetTypedAnswer()); } catch(e) {}
}
window.amgiSubmitTypedAnswer = amgiSubmitTypedAnswer;
function amgiEnsureTypedAnswerVisible() {
    var input = document.getElementById('typeans');
    if (!input) return;
    try { input.scrollIntoView({ block: 'center', inline: 'nearest' }); }
    catch(e) { input.scrollIntoView(); }
}
window.amgiEnsureTypedAnswerVisible = amgiEnsureTypedAnswerVisible;
window._typeAnsPress = function() {
    var e = window.event || null;
    if (e && e.key === 'Enter') { e.preventDefault(); amgiSubmitTypedAnswer(); return false; }
    return true;
};
globalThis._typeAnsPress = window._typeAnsPress;

// ── Browser classes ──────────────────────────────────────────────────
function amgiAddBrowserClasses() {
    var ua = navigator.userAgent.toLowerCase();
    function add(c) { if (c) document.documentElement.classList.add(c); }
    if (/ipad/.test(ua)) add('ipad');
    else if (/iphone/.test(ua)) add('iphone');
    else if (/android/.test(ua)) add('android');
    if (/ipad|iphone|ipod/.test(ua)) add('ios');
    if (/ipad|iphone|ipod|android/.test(ua)) add('mobile');
    else if (/linux/.test(ua)) add('linux');
    else if (/windows/.test(ua)) add('win');
    else if (/mac/.test(ua)) add('mac');
    if (/firefox\//.test(ua)) add('firefox');
    else if (/chrome\//.test(ua)) add('chrome');
    else if (/safari\//.test(ua)) add('safari');
}
window.ankiPlatform = /iphone|ipad|ipod/.test(navigator.userAgent.toLowerCase()) ? 'ios' : 'other';
globalThis.ankiPlatform = window.ankiPlatform;

// ===== IO masks =====
function amgiParseIOBorder(value, fallback) {
    var parts = (value || fallback).trim().split(/\s+/);
    var width = parseFloat(parts.shift());
    return {
        width: Number.isFinite(width) ? width : 1,
        color: parts.join(' ') || '#212121'
    };
}
function amgiResolveIOStyle(canvas) {
    var style = getComputedStyle(canvas);
    var activeBorder = amgiParseIOBorder(style.getPropertyValue('--active-shape-border'), '1px #212121');
    var inactiveBorder = amgiParseIOBorder(style.getPropertyValue('--inactive-shape-border'), '1px #212121');
    var highlightBorder = amgiParseIOBorder(style.getPropertyValue('--highlight-shape-border'), '1px #ff8e8e');
    return {
        inactiveColor: style.getPropertyValue('--inactive-shape-color').trim() || '#ffeba2',
        activeColor: style.getPropertyValue('--active-shape-color').trim() || '#ff8e8e',
        highlightColor: style.getPropertyValue('--highlight-shape-color').trim() || '#ff8e8e00',
        inactiveBorderWidth: inactiveBorder.width,
        inactiveBorderColor: inactiveBorder.color,
        activeBorderWidth: activeBorder.width,
        activeBorderColor: activeBorder.color,
        highlightBorderWidth: highlightBorder.width,
        highlightBorderColor: highlightBorder.color
    };
}
window.amgiResolveIOStyle = amgiResolveIOStyle;

function amgiExtractIOShapes(selector) {
    return Array.from(document.querySelectorAll(selector)).map(function(el) {
        var pointsRaw = el.dataset.points;
        var points = null;
        if (pointsRaw) {
            var nums = pointsRaw.trim().split(/[\s,]+/).map(Number).filter(function(v) { return !Number.isNaN(v); });
            points = [];
            for (var i = 0; i + 1 < nums.length; i += 2) points.push({ x: nums[i], y: nums[i+1] });
        }
        return {
            type: el.dataset.shape,
            left: parseFloat(el.dataset.left||'0'), top: parseFloat(el.dataset.top||'0'),
            width: parseFloat(el.dataset.width||'0'), height: parseFloat(el.dataset.height||'0'),
            rx: parseFloat(el.dataset.rx||'0'), ry: parseFloat(el.dataset.ry||'0'),
            angle: parseFloat(el.dataset.angle||'0'),
            text: el.dataset.text||'',
            scale: parseFloat(el.dataset.scale||'1'),
            fontSize: parseFloat(el.dataset.fontSize||'0'),
            fill: el.dataset.fill||'#ffeba2',
            occludeInactive: (el.dataset.occludeInactive||el.dataset.occludeinactive||'')==='1',
            points: points
        };
    });
}
function amgiDrawIOShape(ctx, shape, size, fill, stroke, strokeWidth) {
    strokeWidth = Number.isFinite(strokeWidth) ? strokeWidth : 1;
    if (shape.type === 'text') {
        var fontSize = shape.fontSize > 0 ? shape.fontSize * size.height : 40;
        var scale = shape.scale > 0 ? shape.scale : 1;
        ctx.save(); ctx.font = fontSize + 'px Arial'; ctx.textBaseline = 'top'; ctx.scale(scale, scale);
        var lines = (shape.text || '').split('\n');
        var bm = ctx.measureText('M');
        var fh = bm.actualBoundingBoxAscent + bm.actualBoundingBoxDescent;
        var lh = 1.5 * fh; var maxW = 0;
        var sl = shape.left * size.width / scale, st = shape.top * size.height / scale;
        var angle = shape.angle * Math.PI / 180;
        lines.forEach(function(l) { var w = ctx.measureText(l).width; if (w > maxW) maxW = w; });
        if (angle) { ctx.translate(sl, st); ctx.rotate(angle); ctx.translate(-sl, -st); }
        ctx.fillStyle = '#ffffff';
        ctx.fillRect(sl, st, maxW + 5, lines.length * lh + 5);
        ctx.fillStyle = shape.fill || '#000000';
        lines.forEach(function(l, i) { ctx.fillText(l, sl, st + i * lh); });
        ctx.restore(); return;
    }
    if (shape.type === 'polygon' && shape.points && shape.points.length >= 2) {
        ctx.save(); ctx.beginPath();
        ctx.moveTo(shape.points[0].x * size.width, shape.points[0].y * size.height);
        for (var pi = 1; pi < shape.points.length; pi++)
            ctx.lineTo(shape.points[pi].x * size.width, shape.points[pi].y * size.height);
        ctx.closePath(); ctx.fillStyle = fill; ctx.fill();
        if (stroke) { ctx.strokeStyle = stroke; ctx.lineWidth = strokeWidth; ctx.stroke(); }
        ctx.restore(); return;
    }
    var left = shape.left * size.width, top = shape.top * size.height;
    var angle = shape.angle * Math.PI / 180;
    ctx.save(); ctx.translate(left, top); ctx.rotate(angle);
    if (shape.type === 'rect') {
        var sw = shape.width * size.width, sh = shape.height * size.height;
        ctx.fillStyle = fill; ctx.fillRect(0, 0, sw, sh);
        if (stroke) { ctx.strokeStyle = stroke; ctx.lineWidth = strokeWidth; ctx.strokeRect(0, 0, sw, sh); }
    } else if (shape.type === 'ellipse') {
        var rx = shape.rx * size.width, ry = shape.ry * size.height;
        ctx.beginPath(); ctx.ellipse(rx, ry, rx, ry, 0, 0, 2 * Math.PI);
        ctx.fillStyle = fill; ctx.fill();
        if (stroke) { ctx.strokeStyle = stroke; ctx.lineWidth = strokeWidth; ctx.stroke(); }
    }
    ctx.restore();
}
function amgiHitTestShape(shape, px, py, size) {
    if (shape.type === 'polygon' && shape.points && shape.points.length >= 3) {
        var inside = false;
        for (var i = 0, j = shape.points.length - 1; i < shape.points.length; j = i++) {
            var xi = shape.points[i].x * size.width, yi = shape.points[i].y * size.height;
            var xj = shape.points[j].x * size.width, yj = shape.points[j].y * size.height;
            if (((yi > py) !== (yj > py)) && (px < (xj - xi) * (py - yi) / (yj - yi) + xi)) inside = !inside;
        }
        return inside;
    }
    var angle = shape.angle * Math.PI / 180;
    var ox = shape.left * size.width, oy = shape.top * size.height;
    var dx = px - ox, dy = py - oy;
    var lx = dx * Math.cos(-angle) - dy * Math.sin(-angle);
    var ly = dx * Math.sin(-angle) + dy * Math.cos(-angle);
    if (shape.type === 'rect') {
        return lx >= 0 && lx <= shape.width * size.width && ly >= 0 && ly <= shape.height * size.height;
    } else if (shape.type === 'ellipse') {
        var rx = shape.rx * size.width, ry = shape.ry * size.height;
        var ex = lx - rx, ey = ly - ry;
        return (rx > 0 && ry > 0) ? ((ex*ex)/(rx*rx) + (ey*ey)/(ry*ry)) <= 1 : false;
    }
    return false;
}
var amgiIOOneTimeSetupDone = false;
function amgiSetupImageOcclusion() {
    var container = document.getElementById('image-occlusion-container');
    if (!container) return;
    var img = container.querySelector('img');
    if (!img) return;
    var canvas = document.getElementById('image-occlusion-canvas');
    if (!canvas) {
        canvas = document.createElement('canvas');
        canvas.id = 'image-occlusion-canvas';
        container.appendChild(canvas);
    }
    if (!amgiIOOneTimeSetupDone) {
        window.addEventListener('resize', function() { window.requestAnimationFrame(amgiSetupImageOcclusion); });
        amgiIOOneTimeSetupDone = true;
    }
    function waitForImg(cb) {
        if (!img || img.complete) { cb(); return; }
        var fn = function() { img.removeEventListener('load', fn); img.removeEventListener('error', fn); cb(); };
        img.addEventListener('load', fn); img.addEventListener('error', fn);
    }
    waitForImg(function() {
        window.requestAnimationFrame(function() {
            var canvasRef = document.getElementById('image-occlusion-canvas');
            if (!canvasRef) return;
            var dpr = window.devicePixelRatio || 1;
            var width = img.offsetWidth, height = img.offsetHeight;
            if (!width || !height) return;
            canvasRef.style.width = width + 'px'; canvasRef.style.height = height + 'px';
            canvasRef.width = width * dpr; canvasRef.height = height * dpr;
            function collectShapes() {
                var shapes = [];
                ['cloze-inactive','cloze','cloze-highlight'].forEach(function(cls) {
                    amgiExtractIOShapes('.' + cls + '[data-shape]').forEach(function(s) {
                        s._cls = cls; s._revealed = false; shapes.push(s);
                    });
                });
                container._amgiIOShapes = shapes;
            }
            function visibleShapes() {
                return (container._amgiIOShapes || []).filter(function(s) {
                    if (s._revealed) return false;
                    if (container._amgiMasksHidden) return false;
                    if (s._cls === 'cloze-inactive') return !!s.occludeInactive;
                    return true;
                });
            }
            function redraw() {
                var ctx = canvasRef.getContext('2d');
                if (!ctx) return;
                ctx.setTransform(1, 0, 0, 1, 0, 0);
                ctx.clearRect(0, 0, canvasRef.width, canvasRef.height);
                ctx.scale(dpr, dpr);
                var masksHidden = !!container._amgiMasksHidden;
                canvasRef.style.pointerEvents = amgiIsAnswerSide() && !masksHidden ? 'auto' : 'none';
                canvasRef.style.cursor = amgiIsAnswerSide() && !masksHidden ? 'pointer' : 'default';
                var style = amgiResolveIOStyle(canvasRef);
                var size = { width: width, height: height };
                visibleShapes().forEach(function(s) {
                    var fill;
                    var borderColor;
                    var borderWidth;
                    if (s._cls === 'cloze-inactive') {
                        fill = s.fill !== '#ffeba2' ? s.fill : style.inactiveColor;
                        borderColor = style.inactiveBorderColor;
                        borderWidth = style.inactiveBorderWidth;
                    } else if (s._cls === 'cloze') {
                        fill = style.activeColor;
                        borderColor = style.activeBorderColor;
                        borderWidth = style.activeBorderWidth;
                    } else {
                        fill = style.highlightColor;
                        borderColor = style.highlightBorderColor;
                        borderWidth = style.highlightBorderWidth;
                    }
                    amgiDrawIOShape(ctx, s, size, fill, borderColor, borderWidth);
                });
            }
            container._amgiRedrawIO = redraw;
            collectShapes();
            if (!canvasRef.dataset.amgiRevealBound) {
                canvasRef.addEventListener('click', function(event) {
                    if (!amgiIsAnswerSide() || container._amgiMasksHidden) return;
                    var rect = canvasRef.getBoundingClientRect();
                    var px = event.clientX - rect.left, py = event.clientY - rect.top;
                    var size = { width: img.offsetWidth, height: img.offsetHeight };
                    var shapes = container._amgiIOShapes || [];
                    for (var i = shapes.length - 1; i >= 0; i--) {
                        if (amgiHitTestShape(shapes[i], px, py, size)) {
                            shapes[i]._revealed = !shapes[i]._revealed;
                            redraw(); break;
                        }
                    }
                });
                canvasRef.dataset.amgiRevealBound = '1';
            }
            var toggleBtn = document.getElementById('toggle') || document.querySelector('.toggle');
            var hasInactiveMasks = !!document.querySelector('[data-occludeinactive="1"], [data-occludeInactive="1"]');
            container._amgiToggleMasks = function(event) {
                if (event) { event.preventDefault(); event.stopPropagation(); }
                container._amgiMasksHidden = !container._amgiMasksHidden;
                if (!container._amgiMasksHidden)
                    (container._amgiIOShapes || []).forEach(function(s) { s._revealed = false; });
                if (toggleBtn) toggleBtn.setAttribute('aria-pressed', container._amgiMasksHidden ? 'true' : 'false');
                redraw();
            };
            if (toggleBtn) {
                toggleBtn.type = 'button';
                toggleBtn.setAttribute('aria-pressed', container._amgiMasksHidden ? 'true' : 'false');
                if (!amgiIsAnswerSide() || !hasInactiveMasks) { toggleBtn.style.display = 'none'; }
                else {
                    toggleBtn.style.display = '';
                    if (!toggleBtn.dataset.amgiToggleBound) {
                        toggleBtn.addEventListener('click', function(e) { if (container._amgiToggleMasks) container._amgiToggleMasks(e); });
                        toggleBtn.dataset.amgiToggleBound = '1';
                    }
                }
            }
            redraw();
        });
    });
}
window.amgiSetupImageOcclusion = amgiSetupImageOcclusion;

// anki.imageOcclusion / anki.setupImageCloze compat shims
var anki = globalThis.anki || {};
globalThis.anki = anki; window.anki = anki;
anki.addBrowserClasses = amgiAddBrowserClasses;
anki.imageOcclusion = anki.imageOcclusion || {};
anki.imageOcclusion.setup = amgiSetupImageOcclusion;
anki.imageOcclusion.drawShape = amgiDrawIOShape;
anki.imageOcclusion.Shape = anki.imageOcclusion.Shape || function Shape() {};
anki.imageOcclusion.Text = anki.imageOcclusion.Text || function Text() {};
anki.imageOcclusion.Rectangle = anki.imageOcclusion.Rectangle || function Rectangle() {};
anki.imageOcclusion.Ellipse = anki.imageOcclusion.Ellipse || function Ellipse() {};
anki.imageOcclusion.Polygon = anki.imageOcclusion.Polygon || function Polygon() {};
anki.setupImageCloze = function() { amgiSetupImageOcclusion(); };
amgiAddBrowserClasses();

// Keep the initial centered position after rendering. Template timers and
// other late content can grow downward without lifting the question.
function amgiAnchorCenteredCard(qa, state, previousAnchor) {
    var body = document.body;
    body.classList.remove('amgi-anchored');
    qa.style.removeProperty('--amgi-card-anchor');
    if (state && state.alignTop) return;
    var padding = parseFloat(window.getComputedStyle(body).paddingTop) || 0;
    var offset = Math.max(0, qa.getBoundingClientRect().top - body.getBoundingClientRect().top - padding);
    qa.style.setProperty('--amgi-card-anchor', previousAnchor || offset + 'px');
    body.classList.add('amgi-anchored');
}

// ── Core QA update (mirrors upstream _updateQA) ──────────────────────
async function amgiUpdateQA(html, state, onupdate, onshown) {
    window.onUpdateHook = [];
    window.onShownHook = [];
    if (typeof onupdate === 'function') window.onUpdateHook.push(onupdate);
    if (typeof onshown === 'function') window.onShownHook.push(onshown);

    var qa = document.getElementById('qa');
    if (!qa) return;
    delete qa.dataset.amgiReviewTap;

    stopAllSystemAudio();
    var normalizedHTML = amgiNormalizeMathJaxMarkup(html || '');
    var needsMathJax = amgiContainsMathJaxMarkup(normalizedHTML);
    var preloadPromise = amgiPreloadResources(normalizedHTML);
    var mathJaxPromise = needsMathJax ? amgiEnsureMathJaxReady(1500) : Promise.resolve(null);

    try {
        await preloadPromise;
        // Carry the question's settled offset and scroll position through the flip.
        var previousAnchor = state && state.isAnswerSide
            ? qa.style.getPropertyValue('--amgi-card-anchor') : '';
        var previousScrollY = state && state.isAnswerSide ? window.scrollY : null;
        // Keep the previous card visible while resources warm, and only
        // hide right before swapping the DOM to avoid blank-frame flashes.
        qa.style.transition = 'none';
        qa.style.opacity = '0';
        if (state && typeof state.cardCSS === 'string') {
            amgiSetCardCSS(state.cardCSS);
        }
        amgiApplyCardState(state || {});

        try { await amgiSetInnerHTML(qa, normalizedHTML); }
        catch(e) { qa.innerHTML = '<div>Error: ' + String(e).replace(/\n/g,'<br>') + '</div>'; }

        await amgiRunHooks(window.onUpdateHook);

        if (needsMathJax) {
            try {
                var mathJax = await mathJaxPromise;
                if (mathJax) {
                    if (typeof mathJax.typesetClear === 'function') {
                        mathJax.typesetClear();
                    }
                    await mathJax.typesetPromise([qa])
                        .catch(function(error) { console.error('MathJax failed', error); });
                }
            } catch (error) {
                console.error('MathJax unavailable', error);
            }
        }

        // Detect missing media
        document.querySelectorAll('img').forEach(function(img) {
            img.onerror = function() {
                var hint = document.createElement('span');
                hint.className = 'missing-media';
                hint.textContent = '⚠ ' + (img.getAttribute('src') || 'image');
                img.replaceWith(hint);
            };
            if (img.complete && img.naturalWidth === 0 && img.src) img.onerror();
        });
        document.querySelectorAll('.sound-btn').forEach(function(span) {
            var audio = span.querySelector('audio');
            if (!audio) return;
            audio.onerror = function() {
                var hint = document.createElement('span');
                hint.className = 'missing-media';
                hint.textContent = '⚠ ' + (audio.getAttribute('src') || 'audio');
                span.replaceWith(hint);
            };
        });

        var typeInput = document.getElementById('typeans');
        if (typeInput) {
            var ensureVisible = function() { window.setTimeout(amgiEnsureTypedAnswerVisible, 180); };
            typeInput.addEventListener('focus', ensureVisible);
            typeInput.addEventListener('click', ensureVisible);
            typeInput.addEventListener('input', ensureVisible);
            typeInput.focus(); ensureVisible();
        }

        amgiSetupImageOcclusion();
        await amgiRunHooks(window.onShownHook);
        try {
            amgiApplyOLED(window.__amgiAppearance.oled);
            amgiApplyCompact(qa, !!(state && state.isAnswerSide), window.__amgiAppearance.compact);
            amgiAppliedAppearanceKey = amgiAppearanceKey(
                state && state.reviewTapToken, !!(state && state.isAnswerSide)
            );
        } catch (e) {
            console.error('amgiAppearance update failed', e);
        }
        amgiAnchorCenteredCard(qa, state, previousAnchor);
        if (previousScrollY !== null) window.scrollTo(0, previousScrollY);
        if (state && state.reviewTapToken) qa.dataset.amgiReviewTap = state.reviewTapToken;
        // Read by the grading tap script, which lets edge taps on the answer grade.
        qa.dataset.amgiAnswerSide = state && state.isAnswerSide ? '1' : '';
    } finally {
        // Avoid a forced fade-in on every flip/next-card update; it reads
        // as a content reload once MathJax and scripts are involved.
        qa.style.transition = 'none';
        qa.style.opacity = '1';
        amgiScheduleCardThemeReport();
    }
}

// ── Serial queue (mirrors upstream _queueAction) ─────────────────────
function amgiQueueAction(action) {
    window.__amgiUpdateQueue = (window.__amgiUpdateQueue || Promise.resolve())
        .catch(function() {})
        .then(action)
        .catch(function(e) { console.error('amgiUpdateQA failed', e); });
}

// ── Public API called from Swift via evaluateJavaScript ───────────────
function _showQuestion(html, prefetchHTML, bodyclass, autoplay, replayMode, alignTop, bodyPaddingBottom, cardPaddingBottom, reviewTapToken, cardCSS) {
    amgiQueueAction(function() {
        return amgiUpdateQA(
            html,
            {
                isAnswerSide: false,
                reviewTapToken: reviewTapToken,
                cardCSS: typeof cardCSS === 'string' ? cardCSS : null,
                bodyClass: bodyclass,
                autoplayEnabled: !!autoplay,
                replayMode: replayMode || 'question',
                alignTop: !!alignTop,
                bodyPaddingBottom: bodyPaddingBottom || 16,
                cardPaddingBottom: cardPaddingBottom || 0,
                prefetchHTML: prefetchHTML || ''
            },
            function() {
                window.scrollTo(0, 0);
                // Reset for the new card so the answer side can use the
                // question-srcs exclusion path on the next flip.
                window.__amgiQuestionAudioSrcs = null;
            },
            function() {
                var typeans = document.getElementById('typeans');
                if (typeans) typeans.focus();
                var hasTemplateManagedMedia = amgiHasTemplateManagedMedia();
                if (amgiAutoplayEnabled() && !hasTemplateManagedMedia) amgiReplayAll(amgiReplayModeValue());
                // Record question-side audio srcs so `answerOnly` mode can
                // exclude them without relying on <hr id=answer> position.
                window.__amgiQuestionAudioSrcs = new Set(
                    amgiReplayItems().map(amgiReplayKey).filter(Boolean)
                );
                var ph = amgiPrefetchHTMLValue();
                if (amgiContainsMathJaxMarkup(html || '') || amgiContainsMathJaxMarkup(ph || '')) {
                    void amgiEnsureMathJaxReady(1500);
                }
                if (ph) amgiAllImagesLoaded().then(function() { return amgiPreloadResources(ph); });
            }
        );
    });
}

function _showAnswer(html, bodyclass, autoplay, replayMode, alignTop, bodyPaddingBottom, cardPaddingBottom, reviewTapToken, cardCSS) {
    amgiQueueAction(function() {
        return amgiUpdateQA(
            html,
            {
                isAnswerSide: true,
                reviewTapToken: reviewTapToken,
                cardCSS: typeof cardCSS === 'string' ? cardCSS : null,
                bodyClass: bodyclass,
                autoplayEnabled: !!autoplay,
                replayMode: replayMode || 'answerOnly',
                alignTop: !!alignTop,
                bodyPaddingBottom: bodyPaddingBottom || 16,
                cardPaddingBottom: cardPaddingBottom || 0,
                prefetchHTML: ''
            },
            null,
            function() {
                var hasTemplateManagedMedia = amgiHasTemplateManagedMedia();
                if (amgiAutoplayEnabled() && !hasTemplateManagedMedia) amgiReplayAll(amgiReplayModeValue());
            }
        );
    });
}

window._showQuestion = _showQuestion;
window._showAnswer = _showAnswer;
</script>
</head>
<body><div id="qa" class="card-frame"></div></body>
</html>

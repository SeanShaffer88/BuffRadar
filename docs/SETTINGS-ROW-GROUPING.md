# Setting row grouping follow-up

The native field candidate's Settings page was visible, but Sean found the labels, help text and adjacent checkboxes difficult to associate. The follow-up preserves the current Settings categories, Simple/Full behavior, search and narration.

Each actionable setting now uses existing muted native-style row chrome. Checkboxes sit immediately before their label; the helper text shares the label indentation. A setting label and its slider or button occupy the same bounded row, with numeric slider text adjacent. Buff and rebuff controls remain separate within one bounded card. Header hierarchy and the brighter keyboard focus outline are retained. Informational text is not boxed.

The exact 1.33.7 candidate source tree (d035e911984b3b9f1ea3502e3c6354fd68ff71cf) was reconstructed from the verified private source patch. Eight focused real-TOC Lua 5.1 fixture cases passed, including native-scroll geometry, measured wrap, six locales, checkbox label-inclusive hit bounds, card/helper token contrast, search, keyboard focus and narration hooks, Simple/Full visibility, and safe mode recovery. These tests do not certify actual visual clipping, color rendering, native physical input, or speech.

The [exact R4 field record](FOREVER_1.33.7_R4_FIELD_20261225.md) confirms that bordered Full/Basic cards and the bounded section jump render in the tested live view. An earlier R2 session confirmed label hit testing and no helper-text activation; those observations are not R4 claims. Final exact R4 full gate passed. Large display scales, localized wrapping, speech, and comprehensive native contrast remain Unverified.

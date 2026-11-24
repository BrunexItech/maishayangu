# Design system — tokens (starting values per §3; confirm in design review)

## Colour

| Token | Light value | Notes |
| --- | --- | --- |
| primary | `#174D3A` deep forest green | Buttons, active nav |
| secondary | muted teal / sage `#4F7C70` | Charts, chips |
| accent | restrained warm gold `#C79A3E` | Highlights, achievements |
| background | warm ivory `#FBF8F2` | Dark-mode palette required (see `design_tokens.dart`) |
| text | charcoal `#1E2420` (not pure black) | Meets WCAG AA (4.5:1) |
| status-positive | accessible green `#2E7D53` | Always paired with icon/label, never colour alone |
| status-warning | accessible amber `#B4790E` | ″ |
| status-negative | accessible red `#B3261E` | ″ |

## Shape, type, spacing

| Token | Value |
| --- | --- |
| radius | 12–16 dp, moderate rounded corners, cards with subtle elevation |
| type | Inter (Latin) / Noto Sans (Kiswahili coverage), supports system scaling to 200% |
| touch target | minimum 48×48 dp |

## App icon brief (§3)

Abstract mark: leaf + human/life form + a subtle upward path, simple silhouette, legible at 48px.
Background deep forest green or rich dark violet; symbol in fresh green/teal or warm ivory with one
restrained accent. No words, tagline, thin lines or scenery. Must be visually distinct from Maisha
Meds, Maisha Fund, Radio Maisha, and the SHA AfyaYangu app — checked before final asset production.
Deliverables: SVG master, Android adaptive icon (foreground/background layers), iOS size set,
monochrome variant for splash/notifications. (Asset production is a design task outside this
engineering pass; `maisha_yangu/lib/app/design_system/` ships with the token values below so UI
work isn't blocked on final artwork.)

## Implementation

Tokens are implemented as Dart constants in
`maisha_yangu/lib/app/design_system/tokens.dart`, with light/dark `ThemeData` built from them in
`maisha_yangu/lib/app/design_system/theme.dart`. No screen hard-codes a colour or spacing value —
everything references a token.

## Reusable components (built incrementally, one per real screen need — §16.1 rule 2: no decorative
components built ahead of a screen that uses them)

Button, text input, KSh amount input, card, chart (with accessible legend + plain-language
sentence), dialog, bottom sheet, tabs, date picker, progress bar, empty state, notification card,
consent sheet, offline banner.

# UI/UX Guidelines — AgriPedia

Checklist applied to **every user-facing change** shipped through `/ship`
(see the `### Design` section of the implementation plan in
`.claude/skills/ship/SKILL.md`). Pure backend changes skip this file
entirely.

Distilled from industry best practices ([Wix — 10 game-changing web design
best practices](https://www.wix.com/blog/web-design-best-practices),
[Websentials — choosing the perfect web design](https://websentials.com.sg/choosing-the-perfect-web-design-a-comprehensive-guide-for-businesses/)),
filtered for AgriPedia: a phone app for amateur gardeners, often used outdoors.

## The checklist

1. **Visual consistency** — reuse existing components, styling utilities,
   spacing, and color conventions before inventing new ones. A new page
   should look like it was always part of the app. Name the existing analog
   you imitated in the implementation plan.
2. **White space** — don't cram. Group related info, separate unrelated;
   sections need breathing room.
3. **Intuitive navigation** — any new page or view must be reachable in
   ≤ 3 clicks from the app's home. Decide the nav entry in the plan, not as
   an afterthought.
4. **Wayfinding** — deep or nested views get a visible page title and, if
   more than one level deep, breadcrumbs or a clear back path. A user should
   always know where they are.
5. **Pair text with visuals — never color alone** — state and status are
   shown with icon/shape + text label + color, so meaning survives
   color-blindness and grayscale screens.
6. **Clear hierarchy** — descriptive headings and subheadings; the page
   scans top-to-bottom without reading every word.
7. **Obvious actions (CTAs)** — one clear primary action per screen.
   Destructive actions look distinct and confirm before executing.
8. **Responsive** — layouts work across the project's supported viewport
   range: phones, 360 dp wide and up, portrait. No horizontal scroll,
   no broken grids.
9. **All four states designed** — loading / empty / error / success are
   deliberate, not accidental. Error states say what failed and what to do
   next. (Required by the ship plan template — this is the why.)
10. **Performance** — lazy-load heavy assets, paginate or virtualize long
    lists, don't fetch what the fold doesn't show.
11. **Accessibility** — sufficient color contrast, keyboard-navigable
    interactive elements, labels on form controls, alt text on meaningful
    images.
12. **Know the audience** — amateur gardeners with no farming background: plain words, and
    advice that says what to do next.

## WCAG 2.2 AA — checkable criteria

Item 11 in detail. Argus (code gate) checks these with the `a11y` lens
(`docs/rubrics/a11y.md`). Each line is a pass or fail check.

- Contrast: 4.5:1 for text; 3:1 for large text and UI parts (1.4.3, 1.4.11).
- Keyboard: every action works with the keyboard; focus is visible (2.1.1, 2.4.7).
- Focus not obscured: sticky parts do not hide the focused element (2.4.11, new in 2.2).
- Target size: pointer targets are at least 24×24 CSS px (2.5.8, new in 2.2).
- Dragging: every drag has a click or tap alternative (2.5.7, new in 2.2).
- Accessible authentication: no cognitive test to log in (3.3.8, new in 2.2).
- Redundant entry: do not ask for the same data two times (3.3.7, new in 2.2).
- Labels; name, role, value: every control has a label and exposes its state (3.3.2, 4.1.2).
- Status messages: announce status changes, for example with `aria-live` (4.1.3).
- Resize and reflow: 200% text and 320 CSS px width work (1.4.4, 1.4.10).

## Nielsen's 10 heuristics — mapping

Argus (code gate) checks these with the `ux` lens (`docs/rubrics/ux.md`).
The table maps each heuristic to the checklist item that covers it. A
heuristic with no item before has a new line here.

| Heuristic | Covered by | New line for the gap |
| --- | --- | --- |
| 1 Visibility of system status | Item 9 (all four states) | — |
| 2 Match between system and the real world | Item 12 (know the audience) | — |
| 3 User control and freedom | — | Give undo, and a cancel for long operations. |
| 4 Consistency and standards | Item 1 (visual consistency) | — |
| 5 Error prevention | Item 7 (destructive actions confirm) | Use constraints before errors (disable, limit, default). |
| 6 Recognition rather than recall | Items 3, 4 (navigation, wayfinding) | Keep the context visible across steps. |
| 7 Flexibility and efficiency of use | — | Give shortcuts or bulk actions to frequent users. |
| 8 Aesthetic and minimalist design | Items 2, 6 (white space, hierarchy) | — |
| 9 Recognize, diagnose, and recover from errors | Item 9 (error states say what to do next) | — |
| 10 Help and documentation | — | Put inline hints on unclear controls. |

## Explicitly not applicable

- SEO: this is a mobile app, not a website.
- Accessible authentication (3.3.8): the app has no login.
- CSS pixel criteria: read them as Flutter logical pixels (dp).

## Known debt

New work follows the checklist. Fix these when you change the screen.

- Item 8 — Weather card (`lib/WeatherPage.dart`) — it has a fixed width of
  370, wider than a 360 dp phone.
- Item 9 — Weather card — a failed request leaves "null°C" and
  "Loading City..." on screen, with no error state.
- Item 11 — Welcome page (`lib/main.dart`) — the white "Continue" text on the
  orange button has too little contrast. With very large text, the white title
  is over the light part of the background.

## How /ship uses this

When the implementation plan includes a `### Design` section, run the
checklist against the design and note any deliberate deviations in the plan
(e.g. "dense table, reduced white space — data triage view"). Reviewers
check the plan against this file; unexplained violations are review
findings, not style preferences.

## How /convene uses this

In v3 (`/convene`), the Design section of the plan uses the same checklist.
After the build, Argus (code gate) reviews the diff with the `a11y`, `ux`,
and `ui` lenses (`docs/rubrics/`). The adapter key `ui_evidence` says if
Argus gets screenshots (`playwright`) or reviews the code only
(`none`). With `none`, the PR body says "no visual check".

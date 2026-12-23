# Rubric: ui (Argus lens `ui`)

**Lens type:** advisory. Report the true severity; the human decides.
**Source:** the project checklist in `docs/UI-GUIDELINES.md`
`[doc: docs/UI-GUIDELINES.md]`. This lens checks visual consistency with
the existing UI.

**UI evidence:** the same rule as `docs/rubrics/a11y.md`. With
`ui_evidence = "none"`, review the code only and say so.

| ID | Item | Check |
| --- | --- | --- |
| C1 | Existing components | The change uses the existing components, styles, spacing, and colors. The plan names the analog that it copied. |
| C2 | Spacing and grouping | Related items are grouped. Items that are not related are separated. |
| C3 | Navigation | A new view is at most 3 clicks from home. The plan defines its nav entry. |
| C4 | Wayfinding | Deep views have a page title and a back path or breadcrumbs. |
| C5 | Hierarchy | Headings describe the content. The page scans from top to bottom. |
| C6 | Primary action | One clear primary action per screen. Destructive actions look different. |
| C7 | Responsive | The layout works across the supported viewport range, with no horizontal scroll. |
| C8 | Deviations | The plan lists every deviation from `docs/UI-GUIDELINES.md` with a reason. A deviation with no reason is a finding. |

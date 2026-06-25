---
name: Readest Systematic Minimalist
colors:
  surface: '#F7F7F8'
  surface-dim: '#ddd9d8'
  surface-bright: '#fdf8f8'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f7f3f2'
  surface-container: '#f1edec'
  surface-container-high: '#ebe7e7'
  surface-container-highest: '#e5e2e1'
  on-surface: '#1c1b1b'
  on-surface-variant: '#444748'
  inverse-surface: '#313030'
  inverse-on-surface: '#f4f0ef'
  outline: '#747878'
  outline-variant: '#c4c7c7'
  surface-tint: '#5f5e5e'
  primary: '#202020'
  on-primary: '#ffffff'
  primary-container: '#353535'
  on-primary-container: '#9f9d9d'
  inverse-primary: '#c8c6c6'
  secondary: '#5e5e5e'
  on-secondary: '#ffffff'
  secondary-container: '#e1dfdf'
  on-secondary-container: '#636262'
  tertiary: '#221f20'
  on-tertiary: '#ffffff'
  tertiary-container: '#383435'
  on-tertiary-container: '#a39c9d'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#e4e2e1'
  primary-fixed-dim: '#c8c6c6'
  on-primary-fixed: '#1b1c1c'
  on-primary-fixed-variant: '#474747'
  secondary-fixed: '#e4e2e2'
  secondary-fixed-dim: '#c7c6c6'
  on-secondary-fixed: '#1b1c1c'
  on-secondary-fixed-variant: '#464747'
  tertiary-fixed: '#e9e1e1'
  tertiary-fixed-dim: '#ccc5c6'
  on-tertiary-fixed: '#1e1b1c'
  on-tertiary-fixed-variant: '#4a4647'
  background: '#FFFFFF'
  on-background: '#1c1b1b'
  surface-variant: '#e5e2e1'
  ink-primary: '#1A1A1A'
typography:
  headline-lg:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '600'
    lineHeight: '1.2'
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: '1.2'
    letterSpacing: -0.01em
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: '1.5'
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: '1.5'
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '500'
    lineHeight: '1'
  label-sm:
    fontFamily: Inter
    fontSize: 10px
    fontWeight: '500'
    lineHeight: '1'
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  margin-page: 2rem
  gutter: 1.5rem
  stack-lg: 24px
  stack-md: 16px
  nav-width: 256px
---

## Brand & Style

Readest is a sophisticated, "quiet" reading environment designed for deep focus and intellectual clarity. The brand personality is scholarly yet modern, evoking the feeling of a high-end, minimalist architectural library. 

The design style is a blend of **Minimalism** and **Modern Corporate** aesthetics. It relies on a rigorous grid, generous whitespace, and a restrained monochromatic palette to minimize cognitive load. The UI prioritizes the "objectness" of digital content, treating book covers as the primary visual interest against a neutral, structured background. The goal is to feel like premium editorial print—calm, authoritative, and timeless.

## Colors

The palette is almost entirely achromatic, utilizing varying degrees of "warm greys" and "cool charcoals" to create depth without introducing the distraction of vibrant hues. 

- **Primary & Ink:** Used for core text and active states. It is a deep charcoal (`#353535` / `#1A1A1A`) rather than pure black to reduce eye strain.
- **Surface Strategy:** The system uses a multi-layered neutral strategy. The main canvas is pure `background` (`#FFFFFF`), while sidebars and headers utilize `surface` and `surface-container` tiers to create subtle structural differentiation.
- **Accents:** Color is reserved strictly for functional feedback, such as progress bars or "New" badges, ensuring the user's focus remains on the book covers.

## Typography

The system utilizes **Inter** exclusively to maintain a utilitarian, Swiss-inspired aesthetic. The typography is highly systematic, relying on weight and letter-spacing rather than color to establish hierarchy.

- **Headlines:** Set with tighter letter-spacing and semi-bold weights to appear "tucked in" and precise.
- **Body & Labels:** Use a standard 1.5 line-height for optimal readability in data-rich areas. 
- **Micro-type:** 10px labels are used for secondary metadata (like percentage counts), ensuring they remain present but subordinate to the main title.

## Layout & Spacing

The layout follows a **Fixed-Sidebar Fluid-Content** model. 

- **Sidebar:** A fixed 64rem (256px) vertical navigation provides a constant anchor.
- **Grid:** The library uses a responsive fluid grid. Elements (book items) scale based on screen width: 2 columns on mobile, 3 on tablet, and up to 5 on large desktops.
- **Rhythm:** An 8px base unit is used for all internal component spacing (padding/margins). Large page margins of 2rem (32px) ensure content feels "framed" rather than cramped.

## Elevation & Depth

Readest rejects heavy shadows in favor of **Tonal Layers** and **Low-Contrast Outlines**.

- **Primary Depth:** Achieved through background color shifts (e.g., `#FFFFFF` main content vs `#F1EDEC` sidebar).
- **Interactive Depth:** Cards and book covers use a very light `shadow-sm` on hover to provide "lift" without breaking the flat editorial aesthetic.
- **Dividers:** Horizontal and vertical borders use `#E5E2E1` (surface-container-highest), acting as structural guides rather than heavy separators.

## Shapes

The shape language is **Rounded** but disciplined. 

- **Containers:** Standard cards, book covers, and buttons use a `0.5rem` (8px) radius.
- **Inputs:** Search bars and specific pill-shaped UI elements use a `full` (9999px) radius to distinguish interactive search fields from structural content.
- **Interactive States:** Hover states for list items in the sidebar use a `0.5rem` radius, creating a soft "block" effect around text.

## Components

- **Buttons & Nav Links:** Navigation items should have a clear "active" state using a background fill (`surface-container-highest`) and a font-weight increase. Icons are 20-24px and use the Material Symbols Outlined style.
- **Book Cards:** These are the primary component. They consist of an aspect-ratio locked image (2:3), followed by a medium-weight title, a variant-color label for the author, and a 4px tall progress bar.
- **Progress Bars:** Backgrounds use `surface-container-highest`. The fill uses the `primary` color.
- **Inputs:** Search fields should be borderless, using `surface-container-high` as a background fill and a circular radius.
- **Add-New Placeholder:** Use a dashed `outline-variant` border and a centered "plus" icon to denote an empty/actionable state.
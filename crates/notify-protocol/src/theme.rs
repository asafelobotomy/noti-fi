//! The `theme` section of `rules.json`: how popups and the notification list look.

use serde::{Deserialize, Serialize};

use crate::config::ser_num;

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(deny_unknown_fields, default, rename_all = "camelCase")]
pub struct Theme {
    pub card: String,
    pub border: String,
    pub text: String,
    pub subtext: String,
    pub button: String,
    pub button_hover: String,
    /// Popup background opacity, 0.1 to 1.
    #[serde(serialize_with = "ser_num")]
    pub opacity: f64,
    /// "" = the system font.
    pub font_family: String,
    /// Body text size in pixels.
    #[serde(serialize_with = "ser_num")]
    pub font_size: f64,
    /// How a popup shows its time left: none, or any of line, circle, frame separated by commas.
    pub timer_style: String,
    /// How popups are drawn: card (the full card) or pill (one slim line that opens into the card).
    pub popup_style: String,
    /// Popups of the same app/site/kind (or group) share one place with a count (a rule or a group can say otherwise).
    pub stack: bool,
    /// An opened stack of pills shows their full cards.
    pub stack_open_pills: bool,
    /// What opens a pill into its card: hover or click.
    pub pill_expand: String,
    /// How roomy a popup is: comfortable, or compact (a smaller icon and tighter spacing).
    pub density: String,
    /// How many lines of a notification's text a popup shows, 0 to 10 (0 = the title only).
    #[serde(serialize_with = "ser_num")]
    pub body_lines: f64,
    /// How a popup arrives: slide (in from its edge), fade, or none (no animation anywhere).
    pub motion: String,
    /// Corner radius of popups and the notification list, in pixels.
    #[serde(serialize_with = "ser_num")]
    pub radius: f64,
    /// A desktop's design tokens as the base of the theme: "auto" (uQ's tokens.json when present), "" or a file path.
    pub tokens: String,
}
impl Default for Theme {
    fn default() -> Self {
        Self {
            card: "#1d1f27".into(),
            border: "#2c2f3a".into(),
            text: "#f2f3f7".into(),
            subtext: "#b9bccb".into(),
            button: "#272a36".into(),
            button_hover: "#323646".into(),
            opacity: 1.0,
            font_family: String::new(),
            font_size: 12.0,
            timer_style: "none".into(),
            popup_style: "card".into(),
            stack: true,
            stack_open_pills: false,
            pill_expand: "hover".into(),
            density: "comfortable".into(),
            body_lines: 4.0,
            motion: "slide".into(),
            radius: 12.0,
            tokens: "auto".into(),
        }
    }
}

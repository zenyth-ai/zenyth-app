//! Your Zenyth account: the hosted pool, charged to your credit. Signed in
//! to once per computer (`auth.rs`), so there is nothing to paste. Its base
//! is the account API's, `auth::hosted_base`, which a test run can move.

use super::{AuthKind, Provider, ProviderInfo, Tier};

pub struct Zenyth;

impl Provider for Zenyth {
    fn info(&self) -> ProviderInfo {
        ProviderInfo {
            name: crate::gateway::ZENYTH,
            base: "https://api.zenyth-ai.com/v1",
            blurb: "Your Zenyth account. Hosted models, charged to your credit. No key.",
            docs: "https://zenyth-ai.com/docs/hosted-models",
            tier: Tier::Credit,
        }
    }

    fn auth(&self) -> AuthKind {
        AuthKind::Account
    }
}

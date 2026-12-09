//! Rejects empty sync endpoints and official AnkiWeb hosts at the FFI boundary.
//!
//! Because `ankitects/anki` (`rslib`) defaults to AnkiWeb when no sync endpoint
//! is supplied, this guard runs in `anki_run_method` before any sync RPC reaches
//! `rslib`.

use prost::Message;

use crate::aux::{error, ErrorKind};

const SYNC_SERVICE_ID: u32 = 1;
const METHOD_SYNC_MEDIA: u32 = 0;
const METHOD_SYNC_LOGIN: u32 = 3;
const METHOD_SYNC_STATUS: u32 = 4;
const METHOD_SYNC_COLLECTION: u32 = 5;
const METHOD_FULL_UPLOAD_OR_DOWNLOAD: u32 = 6;

const BLOCKED_DOMAINS: [&str; 2] = ["ankiweb.net", "ankiuser.net"];

const EMPTY_ENDPOINT_MSG: &str =
    "A self-hosted sync server URL is required. Official AnkiWeb servers are not supported in this fork.";
const ANKIWEB_BLOCKED_MSG: &str =
    "Official AnkiWeb servers are not supported in this fork. Use a self-hosted Anki-compatible sync server instead.";

/// Validates the sync endpoint for sync RPCs before forwarding to `rslib`.
pub(crate) fn check_sync_call(service: u32, method: u32, input: &[u8]) -> Result<(), Vec<u8>> {
    if service != SYNC_SERVICE_ID {
        return Ok(());
    }

    let endpoint: Option<String> = match method {
        METHOD_SYNC_MEDIA | METHOD_SYNC_STATUS => {
            let auth = anki_proto::sync::SyncAuth::decode(input).map_err(|e| {
                error(
                    ErrorKind::InvalidInput,
                    format!("sync guard: invalid SyncAuth payload: {e}"),
                )
            })?;
            auth.endpoint
        }
        METHOD_SYNC_LOGIN => {
            let req = anki_proto::sync::SyncLoginRequest::decode(input).map_err(|e| {
                error(
                    ErrorKind::InvalidInput,
                    format!("sync guard: invalid SyncLoginRequest payload: {e}"),
                )
            })?;
            req.endpoint
        }
        METHOD_SYNC_COLLECTION => {
            let req = anki_proto::sync::SyncCollectionRequest::decode(input).map_err(|e| {
                error(
                    ErrorKind::InvalidInput,
                    format!("sync guard: invalid SyncCollectionRequest payload: {e}"),
                )
            })?;
            req.auth.and_then(|a| a.endpoint)
        }
        METHOD_FULL_UPLOAD_OR_DOWNLOAD => {
            let req =
                anki_proto::sync::FullUploadOrDownloadRequest::decode(input).map_err(|e| {
                    error(
                        ErrorKind::InvalidInput,
                        format!("sync guard: invalid FullUploadOrDownloadRequest payload: {e}"),
                    )
                })?;
            req.auth.and_then(|a| a.endpoint)
        }
        _ => return Ok(()),
    };

    validate_endpoint(endpoint.as_deref())
        .map_err(|msg| error(ErrorKind::InvalidInput, msg.to_string()))
}

pub(crate) fn validate_endpoint(endpoint: Option<&str>) -> Result<(), &'static str> {
    let raw = endpoint.unwrap_or("").trim();
    if raw.is_empty() {
        return Err(EMPTY_ENDPOINT_MSG);
    }

    if let Some(host) = extract_host(raw) {
        if is_blocked_ankiweb_host(&host) {
            return Err(ANKIWEB_BLOCKED_MSG);
        }
    }

    Ok(())
}

fn extract_host(raw: &str) -> Option<String> {
    let without_scheme = match raw.find("://") {
        Some(idx) => &raw[idx + 3..],
        None => raw,
    };

    let authority_end = without_scheme
        .find(['/', '?', '#'])
        .unwrap_or(without_scheme.len());
    let authority = &without_scheme[..authority_end];

    let host_port = match authority.rsplit_once('@') {
        Some((_, after_at)) => after_at,
        None => authority,
    };

    let host = if host_port.starts_with('[') {
        host_port
            .strip_prefix('[')
            .and_then(|rest| rest.split_once(']').map(|(h, _)| h))
            .unwrap_or(host_port)
    } else {
        match host_port.rsplit_once(':') {
            Some((h, _)) => h,
            None => host_port,
        }
    };

    let normalized = host.trim().trim_end_matches('.').to_ascii_lowercase();
    if normalized.is_empty() {
        None
    } else {
        Some(normalized)
    }
}

fn is_blocked_ankiweb_host(host: &str) -> bool {
    BLOCKED_DOMAINS.iter().any(|domain| {
        host == *domain
            || (host.len() > domain.len()
                && host.ends_with(domain)
                && host.as_bytes()[host.len() - domain.len() - 1] == b'.')
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_missing_and_empty_endpoints() {
        assert_eq!(validate_endpoint(None), Err(EMPTY_ENDPOINT_MSG));
        assert_eq!(validate_endpoint(Some("")), Err(EMPTY_ENDPOINT_MSG));
        assert_eq!(validate_endpoint(Some("   \t\n ")), Err(EMPTY_ENDPOINT_MSG));
    }

    #[test]
    fn rejects_ankiweb_and_ankiuser_domains() {
        let blocked = [
            "https://ankiweb.net",
            "https://sync.ankiweb.net",
            "https://sync5.ankiweb.net/sync",
            "https://ANKIWEB.NET.",
            "https://sync.ankiweb.net:443/path",
            "https://ankiuser.net",
            "https://sync.ankiuser.net",
            "sync.ankiweb.net",
            "https://user:pass@sync.ankiweb.net",
        ];
        for url in blocked {
            assert_eq!(
                validate_endpoint(Some(url)),
                Err(ANKIWEB_BLOCKED_MSG),
                "expected blocked for {url}"
            );
        }
    }

    #[test]
    fn accepts_self_hosted_endpoints() {
        let allowed = [
            "https://sync.example.com",
            "https://anki.my-homelab.org:8080/sync",
            "https://my-ankiweb-clone.example.com",
            "https://192.168.1.50:27701",
            "sync.example.org",
        ];
        for url in allowed {
            assert_eq!(
                validate_endpoint(Some(url)),
                Ok(()),
                "expected allowed for {url}"
            );
        }
    }
}

use crate::cancellation::RequestLease;
use crate::manager::{ExtensionManager, ExtensionManagerError};
use mornye_extensions::backend::LyricsRequest as CoreRequest;
use std::sync::Arc;

#[cfg_attr(feature = "uniffi", derive(uniffi::Record))]
pub struct LyricsRequest {
    pub spotify_id: String,
    pub track: String,
    pub artist: String,
    pub file_path: String,
    pub duration_ms: i64,
}

impl From<LyricsRequest> for CoreRequest {
    fn from(request: LyricsRequest) -> Self {
        Self {
            spotify_id: request.spotify_id,
            track: request.track,
            artist: request.artist,
            file_path: request.file_path,
            duration_ms: request.duration_ms,
        }
    }
}

fn check(lease: &Option<Arc<RequestLease>>) -> Result<(), String> {
    lease.as_ref().map_or(Ok(()), |lease| {
        lease
            .inner
            .check_active()
            .map_err(|error| error.to_string())
    })
}

/// Lyrics use the installed manager's root/cache. Native file access shares
/// environment grants; the caller retains platform access through this call.
#[cfg_attr(feature = "uniffi", uniffi::export)]
impl ExtensionManager {
    pub fn embed_lyrics_to_file(
        &self,
        path: String,
        lyrics: String,
        lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        self.inner
            .embed_lyrics_to_file(&path, &lyrics, &|| check(&lease))
            .map_err(ExtensionManagerError::Operation)
    }

    pub fn get_lyrics_lrc(
        &self,
        _request: LyricsRequest,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Ok(String::new())
    }

    pub fn get_lyrics_lrc_with_source(
        &self,
        _request: LyricsRequest,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Ok(r#"{"lyrics":"","source":"offline","instrumental":false}"#.into())
    }

    /// Disabled in offline local-only mode.
    pub fn get_lyrics_from_provider(
        &self,
        _provider: String,
        _request: LyricsRequest,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Ok(r#"{"lyrics":"","source":"offline","instrumental":false}"#.into())
    }

    pub fn get_enabled_lyrics_providers_json(&self) -> Result<String, ExtensionManagerError> {
        Ok("[]".into())
    }

    pub fn fetch_and_save_lyrics(
        &self,
        _request: LyricsRequest,
        _output_path: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<(), ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: online lyrics fetching is disabled".into(),
        ))
    }

    pub fn set_lyrics_providers_json(
        &self,
        _providers_json: String,
    ) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    pub fn set_lyrics_fetch_options_json(
        &self,
        _options_json: String,
    ) -> Result<(), ExtensionManagerError> {
        Ok(())
    }
}

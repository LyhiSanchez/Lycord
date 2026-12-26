use crate::cancellation::RequestLease;
use crate::manager::{ExtensionManager, ExtensionManagerError};
use std::sync::Arc;

fn check(lease: &Option<Arc<RequestLease>>) -> Result<(), String> {
    lease.as_ref().map_or(Ok(()), |lease| {
        lease
            .inner
            .check_active()
            .map_err(|error| error.to_string())
    })
}

/// Metadata, platform resolution and installed extensions share one root.
/// Run network operations on a native background thread and retain any lease.
#[cfg_attr(feature = "uniffi", uniffi::export)]
impl ExtensionManager {
    pub fn handle_url_json(&self, _url: String) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation("url_not_recognized".into()))
    }

    pub fn custom_search_json(
        &self,
        _extension_id: String,
        _query: String,
        _options_json: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Ok("[]".into())
    }

    pub fn get_extension_related_tracks_json(
        &self,
        _extension_id: String,
        _seeds_json: String,
        _options_json: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Ok("[]".into())
    }

    pub fn get_extension_home_feed_json(
        &self,
        _extension_id: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Ok(r#"{"sections":[]}"#.into())
    }

    pub fn find_collection_across_extensions_json(
        &self,
        _request_json: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Ok("[]".into())
    }

    pub fn fetch_music_brainz_genre_by_isrc(
        &self,
        _isrc: String,
        lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        check(&lease).map_err(ExtensionManagerError::Operation)?;
        Ok(String::new())
    }

    pub fn fetch_music_brainz_album_artist_by_isrc(
        &self,
        _isrc: String,
        _album_name: String,
        lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        check(&lease).map_err(ExtensionManagerError::Operation)?;
        Ok(String::new())
    }

    pub fn get_provider_metadata_json(
        &self,
        _provider_id: String,
        _resource_type: String,
        _resource_id: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: remote catalog metadata is disabled".into(),
        ))
    }

    pub fn set_metadata_language(&self, _tag: String) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    /// No-op in offline local-only mode.
    pub fn set_song_link_region(&self, _region: String) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    pub fn get_track_cache_size(&self) -> Result<u64, ExtensionManagerError> {
        self.inner
            .get_track_cache_size()
            .map_err(ExtensionManagerError::Operation)
    }

    pub fn clear_track_id_cache(&self) -> Result<(), ExtensionManagerError> {
        self.inner
            .clear_track_id_cache()
            .map_err(ExtensionManagerError::Operation)
    }

    pub fn get_deezer_extended_metadata(
        &self,
        _track_id: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: Deezer lookups are disabled".into(),
        ))
    }

    pub fn search_deezer_by_isrc_for_item_id(
        &self,
        _isrc: String,
        _item_id: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: Deezer lookups are disabled".into(),
        ))
    }

    pub fn convert_spotify_to_deezer(
        &self,
        _resource_type: String,
        _spotify_id: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: Spotify/Deezer conversion is disabled".into(),
        ))
    }

    pub fn get_track_platform_links_json(
        &self,
        _spotify_id: String,
        _isrc: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Ok("{}".into())
    }

    pub fn reenrich_file(
        &self,
        _request_json: String,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: online tag re-enrichment is disabled".into(),
        ))
    }
}

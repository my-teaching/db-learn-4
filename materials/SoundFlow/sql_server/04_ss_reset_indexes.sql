USE SoundFlow;
GO
-- Сброс ТОЛЬКО дополнительных индексов демонстраций.
DROP INDEX IF EXISTS ix_sf_history_track_user ON soundflow.listening_history;
DROP INDEX IF EXISTS ix_sf_playlists_user ON soundflow.playlists;
DROP INDEX IF EXISTS ix_sf_history_track_date ON soundflow.listening_history;
DROP INDEX IF EXISTS ix_sf_history_played ON soundflow.listening_history;
DROP INDEX IF EXISTS ix_sf_history_user_latest ON soundflow.listening_history;
DROP INDEX IF EXISTS ix_sf_history_user_date ON soundflow.listening_history;
DROP INDEX IF EXISTS ix_sf_albums_artist ON soundflow.albums;
DROP INDEX IF EXISTS ix_sf_tracks_album ON soundflow.tracks;
GO
UPDATE STATISTICS soundflow.listening_history;
GO

-- Сброс ТОЛЬКО дополнительных индексов, созданных демонстрациями.
-- Первичные и внешние ключи, данные и структура не изменяются.
DROP INDEX IF EXISTS soundflow.ix_sf_history_track_user;
DROP INDEX IF EXISTS soundflow.ix_sf_playlists_user;
DROP INDEX IF EXISTS soundflow.ix_sf_history_track_date;
DROP INDEX IF EXISTS soundflow.ix_sf_history_played;
DROP INDEX IF EXISTS soundflow.ix_sf_history_user_latest;
DROP INDEX IF EXISTS soundflow.ix_sf_history_user_date;
DROP INDEX IF EXISTS soundflow.ix_sf_albums_artist;
DROP INDEX IF EXISTS soundflow.ix_sf_tracks_album;
ANALYZE soundflow.listening_history;

USE DB;
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS user_movie_favorite (
  user_id     BIGINT NOT NULL,
  movie_id    BIGINT NOT NULL,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, movie_id),
  INDEX idx_favorite_movie (movie_id, create_time),
  CONSTRAINT fk_favorite_user FOREIGN KEY (user_id) REFERENCES `user`(id) ON DELETE CASCADE,
  CONSTRAINT fk_favorite_movie FOREIGN KEY (movie_id) REFERENCES movie(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户影片收藏';

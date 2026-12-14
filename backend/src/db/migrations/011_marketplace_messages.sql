CREATE TABLE marketplace_threads (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  listing_id BIGINT UNSIGNED NULL,
  buyer_id BIGINT UNSIGNED NOT NULL,
  seller_id BIGINT UNSIGNED NOT NULL,
  listing_title VARCHAR(120) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_listing_buyer (listing_id, buyer_id),
  INDEX idx_thread_seller (seller_id, id),
  FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE SET NULL,
  FOREIGN KEY (buyer_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (seller_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
ALTER TABLE messages
  ADD COLUMN thread_id BIGINT UNSIGNED NULL,
  ADD INDEX idx_messages_thread (thread_id, id),
  ADD INDEX idx_messages_unread (recipient_id, is_read, id),
  ADD CONSTRAINT fk_messages_market_thread FOREIGN KEY (thread_id)
    REFERENCES marketplace_threads(id) ON DELETE CASCADE;

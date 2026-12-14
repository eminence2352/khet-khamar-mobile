CREATE TABLE news (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(200) NOT NULL,
  summary TEXT NOT NULL,
  source_name VARCHAR(100) NOT NULL,
  source_url VARCHAR(500) NOT NULL,
  kind ENUM('news','resource') NOT NULL DEFAULT 'news',
  published_at DATETIME NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Evergreen source links, explicitly resources rather than invented dated news.
INSERT INTO news (title,summary,source_name,source_url,kind) VALUES
('Bangladesh agrometeorological advisories','Visit the Bangladesh Meteorological Department for agricultural weather advisories.','Bangladesh Meteorological Department','https://www.bmd.gov.bd/web/en/p/Agromet-Forecast','resource'),
('Agriculture information and learning','Explore farming information published by the Agriculture Information Service.','Agriculture Information Service','https://ais.gov.bd/','resource'),
('Agricultural extension resources','Find extension services, crop resources and notices from the Department of Agricultural Extension.','Department of Agricultural Extension','https://dae.gov.bd/','resource');

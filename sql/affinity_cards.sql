-- Sample spells and background cropping for affinity cards (acore_characters, MySQL 8.0).
-- Run ONCE, after affinity_migration.sql and before using patch 010.
ALTER TABLE `aa_affinity`
  ADD COLUMN `Spell1` int unsigned NOT NULL DEFAULT '0',
  ADD COLUMN `Spell2` int unsigned NOT NULL DEFAULT '0',
  ADD COLUMN `Spell3` int unsigned NOT NULL DEFAULT '0',
  ADD COLUMN `BackgroundContentRight`  float NOT NULL DEFAULT '0.79',
  ADD COLUMN `BackgroundContentBottom` float NOT NULL DEFAULT '0.76',
  ADD COLUMN `BackgroundVisibleWidth`  float NOT NULL DEFAULT '0.25';

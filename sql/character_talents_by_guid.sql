-- Saved talents keyed by character GUID (acore_characters, MySQL 8.0).
-- Run with the worldserver STOPPED, after affinity_migration.sql and before using patch 011.
-- The old aaa_custom_specs_backup table is copied, not changed: keep it until you've tested.
CREATE TABLE IF NOT EXISTS `aa_character_talents` (
  `guid`           int unsigned NOT NULL,
  `Specialization` int unsigned NOT NULL,
  `SpellKnown`     int unsigned NOT NULL,
  `AffinityID`     int unsigned NOT NULL DEFAULT '0',
  PRIMARY KEY (`guid`,`Specialization`,`SpellKnown`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT IGNORE INTO `aa_character_talents` (`guid`,`Specialization`,`SpellKnown`,`AffinityID`)
SELECT c.`guid`, b.`Specialization`, b.`SpellKnown`, b.`AffinityID`
FROM `aaa_custom_specs_backup` b
JOIN `characters` c ON c.`name` = b.`Player` COLLATE utf8mb4_bin;

-- Review: saved names with no character today (renamed or deleted). These rows are NOT copied.
SELECT b.`Player`, COUNT(*) AS `saved_spells`
FROM `aaa_custom_specs_backup` b
LEFT JOIN `characters` c ON c.`name` = b.`Player` COLLATE utf8mb4_bin
WHERE c.`guid` IS NULL
GROUP BY b.`Player`;

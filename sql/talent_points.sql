-- Talent points per class and level (acore_characters, MySQL 8.0). Run before patch 015.
-- Each row is the TOTAL available at that level. The server uses the highest row <= the
-- character's level. Affinity talents spend SpecPoints.
CREATE TABLE IF NOT EXISTS `aa_talent_points` (
  `Class`       char(50)     NOT NULL,
  `Level`       int unsigned NOT NULL,
  `ClassPoints` int unsigned NOT NULL DEFAULT '0',
  `SpecPoints`  int unsigned NOT NULL DEFAULT '0',
  `Extra1`      int unsigned NOT NULL DEFAULT '0' COMMENT 'Spare: talent or glyph type',
  `Extra2`      int unsigned NOT NULL DEFAULT '0',
  `Extra3`      int unsigned NOT NULL DEFAULT '0',
  `Extra4`      int unsigned NOT NULL DEFAULT '0',
  `Extra5`      int unsigned NOT NULL DEFAULT '0',
  PRIMARY KEY (`Class`,`Level`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

-- Defaults reproduce the previous formulas for every class, levels 1-80.
-- INSERT IGNORE: running this again never overwrites your own values.
INSERT IGNORE INTO `aa_talent_points` (`Class`,`Level`,`ClassPoints`,`SpecPoints`)
WITH RECURSIVE lv (l) AS (SELECT 1 UNION ALL SELECT l + 1 FROM lv WHERE l < 80),
c (n) AS (
  SELECT 'WARRIOR' UNION ALL SELECT 'PALADIN' UNION ALL SELECT 'HUNTER' UNION ALL SELECT 'ROGUE'
  UNION ALL SELECT 'PRIEST' UNION ALL SELECT 'DEATHKNIGHT' UNION ALL SELECT 'SHAMAN'
  UNION ALL SELECT 'MAGE' UNION ALL SELECT 'WARLOCK' UNION ALL SELECT 'DRUID')
SELECT c.n, lv.l,
  CASE WHEN lv.l >= 69 THEN 30 WHEN lv.l >= 10 THEN 1 + FLOOR((lv.l - 9) / 2) ELSE 0 END,
  CASE WHEN lv.l >= 69 THEN 30 WHEN lv.l >= 11 THEN FLOOR((lv.l - 9) / 2) ELSE 0 END
FROM c CROSS JOIN lv;

-- Example: Death Knights start at 55 with their own curve.
-- UPDATE `aa_talent_points` SET `ClassPoints` = `Level` - 54, `SpecPoints` = `Level` - 55
-- WHERE `Class` = 'DEATHKNIGHT' AND `Level` >= 55;

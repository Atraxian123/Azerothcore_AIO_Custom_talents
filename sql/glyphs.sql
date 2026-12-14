-- Glyph sockets (acore_characters, MySQL 8.0). Run ONCE, after talent_points.sql, before patch 017.
CREATE TABLE IF NOT EXISTS `aa_glyph` (
  `ID`           int unsigned NOT NULL AUTO_INCREMENT,
  `Class`        char(50)     NOT NULL,
  `Type`         tinyint unsigned NOT NULL COMMENT '1 prime, 2 major, 3 minor',
  `SpellID`      int unsigned NOT NULL COMMENT 'Passive spell; must not be used by any talent',
  `MinimumLevel` int unsigned NOT NULL DEFAULT '1',
  `Comment`      varchar(100) NOT NULL DEFAULT '',
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_glyph_spell` (`Class`,`SpellID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

-- Specializations allowed to use a glyph. No rows = every specialization.
CREATE TABLE IF NOT EXISTS `aa_glyph_spec` (
  `IDGlyph`        int unsigned NOT NULL,
  `Specialization` int unsigned NOT NULL,
  PRIMARY KEY (`IDGlyph`,`Specialization`),
  CONSTRAINT `fk_glyphspec` FOREIGN KEY (`IDGlyph`) REFERENCES `aa_glyph` (`ID`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

-- Which socket a saved glyph sits in (type*10 + position). 0 = not a glyph.
ALTER TABLE `aa_character_talents` ADD COLUMN `Socket` int unsigned NOT NULL DEFAULT '0';

-- Sockets per level: Extra1 prime, Extra2 major, Extra3 minor (at most 3 each).
UPDATE `aa_talent_points` SET
  `Extra1` = (`Level` >= 25) + (`Level` >= 50) + (`Level` >= 75),
  `Extra2` = (`Level` >= 25) + (`Level` >= 50) + (`Level` >= 75),
  `Extra3` = (`Level` >= 25) + (`Level` >= 50) + (`Level` >= 75)
WHERE `Extra1` = 0 AND `Extra2` = 0 AND `Extra3` = 0;

-- Example:
-- INSERT INTO `aa_glyph` (`Class`,`Type`,`SpellID`,`Comment`) VALUES ('MAGE', 2, <spell id>, 'My major glyph');

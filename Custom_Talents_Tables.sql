-- --------------------------------------------------------
-- Host:                         127.0.0.1
-- Versione server:              8.0.27 - MySQL Community Server - GPL
-- S.O. server:                  Win64
-- HeidiSQL Versione:            11.2.0.6213
-- --------------------------------------------------------

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET NAMES utf8 */;
/*!50503 SET NAMES utf8mb4 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

-- Dump della struttura di tabella acore_characters.aaa_custom_specs_backup
CREATE TABLE IF NOT EXISTS `aaa_custom_specs_backup` (
  `Player` char(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `Class` char(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `Specialization` int DEFAULT '0',
  `SpellKnown` int DEFAULT '0'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Backup della spec attiva';

-- Dump dei dati della tabella acore_characters.aaa_custom_specs_backup: ~26 rows (circa)
DELETE FROM `aaa_custom_specs_backup`;
/*!40000 ALTER TABLE `aaa_custom_specs_backup` DISABLE KEYS */;
INSERT INTO `aaa_custom_specs_backup` (`Player`, `Class`, `Specialization`, `SpellKnown`) VALUES
	('Magetest', 'MAGE', 1, 90120),
	('Magetest', 'MAGE', 1, 90121),
	('Magetest', 'MAGE', 1, 90058),
	('Magetest', 'MAGE', 1, 90118),
	('Magetest', 'MAGE', 1, 90108),
	('Magetest', 'MAGE', 1, 90117),
	('Magetest', 'MAGE', 1, 90130),
	('Magetest', 'MAGE', 1, 90126),
	('Magetest', 'MAGE', 1, 90116),
	('Magetest', 'MAGE', 1, 90115),
	('Magetest', 'MAGE', 1, 12051),
	('Magetest', 'MAGE', 1, 90144),
	('Magetest', 'MAGE', 1, 90143),
	('Magetest', 'MAGE', 1, 29444),
	('Magetest', 'MAGE', 1, 90111),
	('Magetest', 'MAGE', 1, 90044),
	('Magetest', 'MAGE', 1, 90050),
	('Magetest', 'MAGE', 1, 31640),
	('Magetest', 'MAGE', 1, 90133),
	('Magetest', 'MAGE', 1, 90054),
	('Magetest', 'MAGE', 1, 90059),
	('Magetest', 'MAGE', 1, 56375),
	('Magetest', 'MAGE', 1, 90142),
	('Magetest', 'MAGE', 1, 90135),
	('Magetest', 'MAGE', 1, 90138),
	('Magetest', 'MAGE', 1, 90146),
	('Magetest', 'MAGE', 1, 90048);
/*!40000 ALTER TABLE `aaa_custom_specs_backup` ENABLE KEYS */;

-- Dump della struttura di tabella acore_characters.aaa_custom_spec_active
CREATE TABLE IF NOT EXISTS `aaa_custom_spec_active` (
  `Player` char(50) DEFAULT NULL,
  `Class` char(50) DEFAULT NULL,
  `Specialization` int unsigned NOT NULL DEFAULT '0',
  UNIQUE KEY `Player` (`Player`),
  KEY `Specialization` (`Specialization`) USING BTREE,
  KEY `Class` (`Class`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3 ROW_FORMAT=DYNAMIC;

-- Dump dei dati della tabella acore_characters.aaa_custom_spec_active: ~0 rows (circa)
DELETE FROM `aaa_custom_spec_active`;
/*!40000 ALTER TABLE `aaa_custom_spec_active` DISABLE KEYS */;
/*!40000 ALTER TABLE `aaa_custom_spec_active` ENABLE KEYS */;

-- Dump della struttura di tabella acore_characters.aaa_custom_spell_tab
CREATE TABLE IF NOT EXISTS `aaa_custom_spell_tab` (
  `Class` varchar(32) NOT NULL,
  `Id` int NOT NULL,
  `Name` varchar(64) NOT NULL,
  `TP` int NOT NULL DEFAULT '0',
  `MaxActiveSpells` int NOT NULL DEFAULT '1',
  `Icon` varchar(128) NOT NULL,
  `Background` varchar(255) NOT NULL,
  `SpecSpell` int NOT NULL DEFAULT '0',
  `Description` varchar(512) NOT NULL DEFAULT '',
  `Spell1` int NOT NULL DEFAULT '0',
  `Spell2` int NOT NULL DEFAULT '0',
  `Spell3` int NOT NULL DEFAULT '0',
  `Spell4` int NOT NULL DEFAULT '0',
  `Spell5` int NOT NULL DEFAULT '0',
  `Spell6` int NOT NULL DEFAULT '0',
  `Role1` int NOT NULL DEFAULT '0',
  `Role2` int NOT NULL DEFAULT '0',
  `Stat` varchar(32) NOT NULL DEFAULT '',
  `BackgroundContentRight` float NOT NULL DEFAULT '0.79',
  `BackgroundContentBottom` float NOT NULL DEFAULT '0.76',
  `BackgroundVisibleWidth` float NOT NULL DEFAULT '0.25',
  PRIMARY KEY (`Class`,`Id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

-- Dump dei dati della tabella acore_characters.aaa_custom_spell_tab: ~7 rows (circa)
DELETE FROM `aaa_custom_spell_tab`;
/*!40000 ALTER TABLE `aaa_custom_spell_tab` DISABLE KEYS */;
INSERT INTO `aaa_custom_spell_tab` (`Class`, `Id`, `Name`, `TP`, `MaxActiveSpells`, `Icon`, `Background`, `SpecSpell`, `Description`, `Spell1`, `Spell2`, `Spell3`, `Spell4`, `Spell5`, `Spell6`, `Role1`, `Role2`, `Stat`, `BackgroundContentRight`, `BackgroundContentBottom`, `BackgroundVisibleWidth`) VALUES
	('DRUID', 1, 'Balance', 0, 1, 'spell_nature_starfall', 'Interface/talentframe/talentsclassbackgrounddruidbalance', 91104, 'Take the form of a powerful Moonkin and shift between \ntwo states of eclipse empowering either Nature or Arcane spells.', 24858, 90480, 90405, 48505, 10, 10, 1, 0, 'Intellect', 0.79, 0.76, 0.25),
	('DRUID', 2, 'Feral', 0, 1, 'ability_druid_catform', 'Interface/talentframe/talentsclassbackgrounddruidferal', 91105, 'Shift into a powerful cat to damage your enemies \nor the form of a formidable bear to protect your allies.', 768, 9634, 5217, 6807, 5215, 50334, 2, 1, 'Dexterity', 0.79, 0.76, 0.25),
	('DRUID', 3, 'Guardian', 0, 1, 'ability_racial_bearform', 'Interface/talentframe/talentsclassbackgrounddruidrguardian', 91106, 'Shift into a durable bear to protect your allies, \ntap into your brute strength and durability or in the blessings of the moon.', 9634, 6807, 3387, 33745, 61336, 50334, 2, 0, 'Dexterity', 0.79, 0.76, 0.25),
	('DRUID', 4, 'Restoration', 0, 1, 'spell_nature_healingtouch', 'Interface/talentframe/talentsclassbackgrounddruidrestoration', 91107, 'Take on the mantle of a healer by channeling the natural forces \nand help your allies in battle through potent healing over time spells.', 33891, 33763, 50464, 18562, 10, 10, 3, 0, 'Intellect', 0.79, 0.76, 0.25),
	('MAGE', 1, 'Arcane', 0, 1, 'Spell_Holy_MagicalSentry', 'Interface/talentframe/talentsclassbackgroundMageArcane', 90023, 'Manipulate the raw energy of Arcane magic \nand blast your enemies into nothingness', 90022, 90027, 90028, 90031, 10, 10, 1, 0, 'Intellect', 0.79, 0.76, 0.25),
	('MAGE', 2, 'Fire', 0, 1, 'Spell_Fire_FireBolt02', 'Interface/talentframe/talentsclassbackgroundMageFire', 90024, 'Manipulate the raw energy of Arcane magic \nand blast your enemies into nothingness', 90022, 5143, 44425, 54646, 10, 10, 1, 0, 'Intellect', 0.69, 0.66, 0.25),
	('MAGE', 3, 'Frost', 0, 1, 'Spell_Frost_FrostBolt02', 'Interface/talentframe/talentsclassbackgroundMageFrost', 90025, 'Manipulate the raw energy of Arcane magic \nand blast your enemies into nothingness', 90022, 5143, 44425, 54646, 10, 10, 1, 0, 'Intellect', 0.79, 0.76, 0.25);
/*!40000 ALTER TABLE `aaa_custom_spell_tab` ENABLE KEYS */;

-- Dump della struttura di tabella acore_characters.aaa_custom_spell_tab_old
CREATE TABLE IF NOT EXISTS `aaa_custom_spell_tab_old` (
  `CLASS` char(50) DEFAULT 'placeholder',
  `SpecID` int unsigned NOT NULL DEFAULT '0',
  `Name` char(50) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT 'placeholder',
  `TP` int unsigned NOT NULL DEFAULT '0',
  `maxActiveSpells` int unsigned NOT NULL DEFAULT '1',
  `Icon` char(255) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT '0',
  `background` char(255) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT 'placeholder',
  `SpecSpell` int unsigned NOT NULL DEFAULT '0',
  `Description` char(255) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT 'placeholder',
  `Spell1` int unsigned NOT NULL DEFAULT '0',
  `Spell2` int unsigned NOT NULL DEFAULT '0',
  `Spell3` int unsigned NOT NULL DEFAULT '0',
  `Spell4` int unsigned NOT NULL DEFAULT '0',
  `Spell5` int unsigned NOT NULL DEFAULT '0',
  `Spell6` int unsigned NOT NULL DEFAULT '0',
  `Role1` int unsigned DEFAULT '1',
  `Role2` int unsigned DEFAULT '0',
  `Stat` char(255) DEFAULT 'placeholder'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3 ROW_FORMAT=DYNAMIC;

-- Dump dei dati della tabella acore_characters.aaa_custom_spell_tab_old: ~5 rows (circa)
DELETE FROM `aaa_custom_spell_tab_old`;
/*!40000 ALTER TABLE `aaa_custom_spell_tab_old` DISABLE KEYS */;
INSERT INTO `aaa_custom_spell_tab_old` (`CLASS`, `SpecID`, `Name`, `TP`, `maxActiveSpells`, `Icon`, `background`, `SpecSpell`, `Description`, `Spell1`, `Spell2`, `Spell3`, `Spell4`, `Spell5`, `Spell6`, `Role1`, `Role2`, `Stat`) VALUES
	('DRUID', 1, 'Balance', 0, 1, 'spell_nature_starfall', 'Interface/talentframe/talentsclassbackgrounddruidbalance', 91104, 'Take the form of a powerful Moonkin and shift between \\ntwo states of eclipse empowering either Nature or Arcane spells.', 24858, 90480, 90405, 48505, 10, 10, 1, 0, 'Intellect'),
	('DRUID', 2, 'Feral', 0, 1, 'ability_druid_catform', 'Interface/talentframe/talentsclassbackgrounddruidferal', 91105, 'Shift into a powerful cat to damage your enemies \\nor the form of a formidable bear to protect your allies.', 768, 9634, 5217, 6807, 5215, 50334, 2, 0, 'Dexterity'),
	('DRUID', 3, 'Guardian', 0, 1, 'ability_racial_bearform', 'Interface/talentframe/talentsclassbackgrounddruidguardian', 91106, 'Shift into a durable bear to protect your allies, \\ntap into your brute strength and durability or in the blessings of the moon.', 9634, 6807, 3387, 33745, 61336, 50334, 2, 1, 'Dexterity \\nStamina'),
	('DRUID', 4, 'Restoration', 0, 1, 'spell_nature_healingtouch', 'Interface/talentframe/talentsclassbackgrounddruiidrestoration', 91107, 'Take on the mantle of a healer by channeling the natural forces \\nand help your allies in battle through potent healing over time spells.', 33891, 33763, 50464, 18562, 10, 10, 3, 0, 'Intellect \\nSpirit'),
	('PLACEHOLDER', 5, 'Starseeker', 0, 1, 'spell_druid_equinox', 'Interface/talentframe/talentsclassbackgrounddruiidbalance', 0, 'placeholder', 0, 0, 0, 0, 0, 0, 1, 0, 'placeholder');
/*!40000 ALTER TABLE `aaa_custom_spell_tab_old` ENABLE KEYS */;

-- Dump della struttura di tabella acore_characters.aaa_custom_talent_slots
CREATE TABLE IF NOT EXISTS `aaa_custom_talent_slots` (
  `Class` char(50) NOT NULL DEFAULT '0',
  `Specialization` int NOT NULL DEFAULT '0',
  `SpellRank1` int unsigned NOT NULL DEFAULT '0',
  `SpellRank2` int unsigned NOT NULL DEFAULT '0',
  `SpellRank3` int unsigned NOT NULL DEFAULT '0',
  `SpellRank4` int unsigned NOT NULL DEFAULT '0',
  `SpellRank5` int unsigned NOT NULL DEFAULT '0',
  `Talent_Type` char(50) NOT NULL DEFAULT '',
  `Specialization_Type` char(50) NOT NULL DEFAULT '',
  `row` int unsigned NOT NULL DEFAULT '0',
  `column` int unsigned NOT NULL DEFAULT '0',
  `requiredspell1` int unsigned NOT NULL DEFAULT '0',
  `requiredspell2` int unsigned NOT NULL DEFAULT '0',
  `requiredspell3` int unsigned NOT NULL DEFAULT '0',
  `requiredspell4` int unsigned NOT NULL DEFAULT '0',
  `requiredspell5` int unsigned NOT NULL DEFAULT '0',
  `requiredspell6` int unsigned NOT NULL DEFAULT '0',
  `requiredspell7` int unsigned NOT NULL DEFAULT '0',
  `requiredspell8` int unsigned NOT NULL DEFAULT '0',
  `requiredspell9` int unsigned NOT NULL DEFAULT '0',
  `Top` int unsigned NOT NULL DEFAULT '0',
  `TopRight` int unsigned NOT NULL DEFAULT '0',
  `Right` int unsigned NOT NULL DEFAULT '0',
  `BottomRight` int unsigned NOT NULL DEFAULT '0',
  `Bottom` int unsigned NOT NULL DEFAULT '0',
  `BottomLeft` int unsigned NOT NULL DEFAULT '0',
  `Left` int unsigned NOT NULL DEFAULT '0',
  `TopLeft` int unsigned NOT NULL DEFAULT '0',
  `MinumumRequiredTalents` int unsigned NOT NULL DEFAULT '0',
  `MinimumRequiredLevel` int unsigned NOT NULL DEFAULT '10',
  `MinimumSpecificRequired` int unsigned NOT NULL DEFAULT '0',
  `Commento` char(50) DEFAULT NULL,
  `Tipo di talent tree` char(50) DEFAULT NULL,
  KEY `Class` (`Class`),
  KEY `Specialization` (`Specialization`),
  KEY `SpellRank1` (`SpellRank1`),
  KEY `SpellRank2` (`SpellRank2`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

-- Dump dei dati della tabella acore_characters.aaa_custom_talent_slots: ~19 rows (circa)
DELETE FROM `aaa_custom_talent_slots`;
/*!40000 ALTER TABLE `aaa_custom_talent_slots` DISABLE KEYS */;
INSERT INTO `aaa_custom_talent_slots` (`Class`, `Specialization`, `SpellRank1`, `SpellRank2`, `SpellRank3`, `SpellRank4`, `SpellRank5`, `Talent_Type`, `Specialization_Type`, `row`, `column`, `requiredspell1`, `requiredspell2`, `requiredspell3`, `requiredspell4`, `requiredspell5`, `requiredspell6`, `requiredspell7`, `requiredspell8`, `requiredspell9`, `Top`, `TopRight`, `Right`, `BottomRight`, `Bottom`, `BottomLeft`, `Left`, `TopLeft`, `MinumumRequiredTalents`, `MinimumRequiredLevel`, `MinimumSpecificRequired`, `Commento`, `Tipo di talent tree`) VALUES
	('Mage', 1, 90027, 0, 0, 0, 0, 'spell', 'spec', 1, 19, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 10, 1, 'Arcane Missile', 'Mage Arcane Spec'),
	('Mage', 1, 90026, 0, 0, 0, 0, 'passive', 'spec', 2, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Missile Barrage', 'Mage Arcane Spec'),
	('Mage', 1, 90023, 0, 0, 0, 0, 'passive', 'BS', 0, 23, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 0, 'Arcane Mage', 'Mage Arcane LV10'),
	('Mage', 1, 90028, 0, 0, 0, 0, 'passive', 'spec', 2, 18, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Arcane Concentration', 'Mage Arcane Spec'),
	('Mage', 1, 90108, 0, 0, 0, 0, 'passive', 'class', 1, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Arcane Chilling', 'Mage Arcane Class'),
	('Mage', 1, 56376, 0, 0, 0, 0, 'passive', 'class', 1, 5, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Glyph of Frost Nova', 'Mage Arcane Class'),
	('Mage', 1, 56372, 0, 0, 0, 0, 'passive', 'class', 2, 6, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Glyph Ice Block', 'Mage Arcane Class'),
	('Mage', 1, 90113, 90117, 0, 0, 0, 'rank', 'class', 2, 5, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Ice Floes', 'Mage Arcane Class'),
	('Mage', 1, 90046, 90047, 0, 0, 0, 'rank', 'class', 2, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Arcane Fortitude', 'Mage Arcane Class'),
	('Mage', 1, 90050, 0, 0, 0, 0, 'passive', 'class', 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Prismatic Cloak', 'Mage Arcane Class'),
	('Mage', 1, 90076, 0, 0, 0, 0, 'passive', 'class', 3, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Arcane Brilliance', 'Mage Arcane Class'),
	('Mage', 1, 90053, 0, 0, 0, 0, 'spell', 'spec', 0, 18, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 0, 'Arcane Barrage', 'Mage Arcane Spec'),
	('Mage', 1, 28332, 13043, 0, 0, 0, 'choice', 'class', 3, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Frost / Fire Warding', 'Mage Arcane Class'),
	('Mage', 1, 56375, 0, 0, 0, 0, 'passive', 'class', 3, 6, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 1, 'Glyph of Polymorph', 'Mage Arcane Class'),
	('Mage', 1, 90118, 0, 0, 0, 0, 'passive', 'class', 4, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 8, 10, 1, 'Permafrost', 'Mage Arcane Class'),
	('Mage', 1, 90023, 0, 0, 0, 0, 'passive', 'BS', 2, 23, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 10, 0, 'Arcane Mage', 'Mage Arcane LV20'),
	('Mage', 1, 90023, 0, 0, 0, 0, 'passive', 'BS', 4, 23, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 10, 0, 'Arcane Mage', 'Mage Arcane LV30'),
	('Mage', 1, 90023, 0, 0, 0, 0, 'passive', 'BS', 6, 23, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 10, 0, 'Arcane Mage', 'Mage Arcane LV40'),
	('Mage', 1, 90023, 0, 0, 0, 0, 'passive', 'BS', 8, 23, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 10, 0, 'Arcane Mage', 'Mage Arcane LV50');
/*!40000 ALTER TABLE `aaa_custom_talent_slots` ENABLE KEYS */;

-- Dump della struttura di tabella acore_characters.aa_specialization
CREATE TABLE IF NOT EXISTS `aa_specialization` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `Class` char(50) NOT NULL DEFAULT '0',
  `Specialization` int NOT NULL DEFAULT '0',
  `Comment` char(100) DEFAULT NULL,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_class_spec` (`Class`,`Specialization`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb3;

-- Dump dei dati della tabella acore_characters.aa_specialization: ~0 rows (circa)
DELETE FROM `aa_specialization`;
/*!40000 ALTER TABLE `aa_specialization` DISABLE KEYS */;
INSERT INTO `aa_specialization` (`ID`, `Class`, `Specialization`, `Comment`) VALUES
	(1, 'Mage', 1, 'Mage Arcane');
/*!40000 ALTER TABLE `aa_specialization` ENABLE KEYS */;

-- Dump della struttura di tabella acore_characters.aa_talents
CREATE TABLE IF NOT EXISTS `aa_talents` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `SpellRank1` int unsigned NOT NULL DEFAULT '0',
  `SpellRank2` int unsigned NOT NULL DEFAULT '0',
  `SpellRank3` int unsigned NOT NULL DEFAULT '0',
  `SpellRank4` int unsigned NOT NULL DEFAULT '0',
  `SpellRank5` int unsigned NOT NULL DEFAULT '0',
  `Talent_Type` char(100) DEFAULT 'passive',
  `Comment` char(100) DEFAULT NULL,
  `Class` char(50) DEFAULT NULL,
  PRIMARY KEY (`ID`)
) ENGINE=InnoDB AUTO_INCREMENT=44 DEFAULT CHARSET=utf8mb3;

-- Dump dei dati della tabella acore_characters.aa_talents: ~35 rows (circa)
DELETE FROM `aa_talents`;
/*!40000 ALTER TABLE `aa_talents` DISABLE KEYS */;
INSERT INTO `aa_talents` (`ID`, `SpellRank1`, `SpellRank2`, `SpellRank3`, `SpellRank4`, `SpellRank5`, `Talent_Type`, `Comment`, `Class`) VALUES
	(1, 90023, 0, 0, 0, 0, 'passive', 'Arcane Mage', 'Mage'),
	(2, 90053, 0, 0, 0, 0, 'spell', 'Arcane Barrage', 'Mage'),
	(3, 90114, 90115, 0, 0, 0, 'choice', 'Frost / Fire Ward', 'Mage'),
	(4, 90117, 0, 0, 0, 0, 'passive', 'Ice Floes', 'Mage'),
	(5, 90089, 0, 0, 0, 0, 'spell', 'Arcane Pulse', 'Mage'),
	(6, 90041, 0, 0, 0, 0, 'passive', 'Cauterize', 'Mage'),
	(7, 90116, 0, 0, 0, 0, 'spell', 'Regeneration', 'Mage'),
	(8, 90126, 0, 0, 0, 0, 'spell', 'Focus Magic', 'Mage'),
	(9, 90120, 0, 0, 0, 0, 'spell', 'Presence of Mind', 'Mage'),
	(10, 90121, 0, 0, 0, 0, 'passive', 'Arcane Potency', 'Mage'),
	(11, 90147, 0, 0, 0, 0, 'passive', 'Burning Determination', 'Mage'),
	(12, 90058, 0, 0, 0, 0, 'passive', 'Improved Counterspell', 'Mage'),
	(13, 90130, 0, 0, 0, 0, 'passive', 'Draining Silence', 'Mage'),
	(14, 90108, 0, 0, 0, 0, 'passive', 'Arcane Chilling', 'Mage'),
	(15, 90131, 90133, 0, 0, 0, 'choice', 'Blinking Shield / Blinking Blaze', 'Mage'),
	(16, 90118, 0, 0, 0, 0, 'passive', 'Permafrost', 'Mage'),
	(17, 90111, 0, 0, 0, 0, 'passive', 'Restorating Focus', 'Mage'),
	(18, 90123, 56375, 0, 0, 0, 'choice', 'Reflective Shield / Master Polymorphist', 'Mage'),
	(19, 31669, 31640, 0, 0, 0, 'choice', 'Frozen Core / Playing With Fire', 'Mage'),
	(20, 12051, 0, 0, 0, 0, 'spell', 'Evocation', 'Mage'),
	(21, 90114, 0, 0, 0, 0, 'passive', 'Arcane Flows', 'Mage'),
	(22, 90142, 0, 0, 0, 0, 'passive', 'Sustaining Spells', 'Mage'),
	(23, 90140, 0, 0, 0, 0, 'passive', 'Torment the Weak', 'Mage'),
	(24, 90047, 0, 0, 0, 0, 'passive', 'Arcane Fortitude', 'Mage'),
	(25, 90062, 0, 0, 0, 0, 'spell', 'Remove Curse', 'Mage'),
	(26, 90050, 0, 0, 0, 0, 'passive', 'Prismatic cloak', 'Mage'),
	(28, 29444, 0, 0, 0, 0, 'passive', 'Magic Absorption', 'Mage'),
	(29, 90115, 0, 0, 0, 0, 'passive', 'Student of the Mind', 'Mage'),
	(30, 90135, 0, 0, 0, 0, 'passive', 'Netherwind Presence', 'Mage'),
	(31, 90137, 0, 0, 0, 0, 'passive', 'Critical Mass', 'Mage'),
	(32, 90054, 0, 0, 0, 0, 'spell', 'Mirror Image', 'Mage'),
	(33, 90138, 0, 0, 0, 0, 'spell', 'Icy Veins', 'Mage'),
	(34, 90143, 0, 0, 0, 0, 'passive', 'Restorative Evocation', 'Mage'),
	(35, 90144, 0, 0, 0, 0, 'passive', 'Rapid Evocation', 'Mage'),
	(36, 90145, 0, 0, 0, 0, 'passive', 'Shielding Evocation Evocation', 'Mage'),
	(37, 90147, 0, 0, 0, 0, 'passive', 'Burning Determination', 'Mage'),
	(38, 90146, 0, 0, 0, 0, 'passive', 'Superior Mana Gem', 'Mage'),
	(39, 90041, 0, 0, 0, 0, 'passive', 'Cauterize', 'Mage'),
	(40, 90044, 0, 0, 0, 0, 'passive', 'Temporal Beacon', 'Mage'),
	(41, 90048, 0, 0, 0, 0, 'passive', 'Spell Power', 'Mage'),
	(42, 90034, 0, 0, 0, 0, 'passive', 'Incanters Absorption', 'Mage'),
	(43, 90059, 0, 0, 0, 0, 'passive', 'Superior Summoning', 'Mage');
/*!40000 ALTER TABLE `aa_talents` ENABLE KEYS */;

-- Dump della struttura di tabella acore_characters.aa_talent_slot
CREATE TABLE IF NOT EXISTS `aa_talent_slot` (
  `ID` int unsigned NOT NULL AUTO_INCREMENT,
  `IDSpec` int unsigned NOT NULL DEFAULT '0',
  `IDTalent` int unsigned NOT NULL DEFAULT '0',
  `Comment` char(100) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `Specialization_Type` char(100) DEFAULT 'BS',
  `row` int unsigned NOT NULL DEFAULT '0',
  `column` int unsigned NOT NULL DEFAULT '0',
  `MinumumRequiredTalents` int unsigned NOT NULL DEFAULT '0',
  `MinimumRequiredLevel` int unsigned NOT NULL DEFAULT '10',
  `MinimumSpecificRequired` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell1` int unsigned NOT NULL DEFAULT '0',
  `Arrow1` char(50) NOT NULL DEFAULT '0',
  `Requiredspell2` int unsigned NOT NULL DEFAULT '0',
  `Arrow2` char(50) NOT NULL DEFAULT '0',
  `Requiredspell3` int unsigned NOT NULL DEFAULT '0',
  `Arrow3` char(50) NOT NULL DEFAULT '0',
  `Requiredspell4` int unsigned NOT NULL DEFAULT '0',
  `Arrow4` char(50) NOT NULL DEFAULT '0',
  `Requiredspell5` int unsigned NOT NULL DEFAULT '0',
  `Arrow5` char(50) NOT NULL DEFAULT '0',
  `Requiredspell6` int unsigned NOT NULL DEFAULT '0',
  `Arrow6` char(50) NOT NULL DEFAULT '0',
  `Requiredspell7` int unsigned NOT NULL DEFAULT '0',
  `Arrow7` char(50) NOT NULL DEFAULT '0',
  `Requiredspell8` int unsigned NOT NULL DEFAULT '0',
  `Arrow8` char(50) NOT NULL DEFAULT '0',
  `Requiredspell9` int unsigned NOT NULL DEFAULT '0',
  `Arrow9` char(50) NOT NULL DEFAULT '0',
  PRIMARY KEY (`ID`)
) ENGINE=InnoDB AUTO_INCREMENT=43 DEFAULT CHARSET=utf8mb3;

-- Dump dei dati della tabella acore_characters.aa_talent_slot: ~31 rows (circa)
DELETE FROM `aa_talent_slot`;
/*!40000 ALTER TABLE `aa_talent_slot` DISABLE KEYS */;
INSERT INTO `aa_talent_slot` (`ID`, `IDSpec`, `IDTalent`, `Comment`, `Specialization_Type`, `row`, `column`, `MinumumRequiredTalents`, `MinimumRequiredLevel`, `MinimumSpecificRequired`, `Requiredspell1`, `Arrow1`, `Requiredspell2`, `Arrow2`, `Requiredspell3`, `Arrow3`, `Requiredspell4`, `Arrow4`, `Requiredspell5`, `Arrow5`, `Requiredspell6`, `Arrow6`, `Requiredspell7`, `Arrow7`, `Requiredspell8`, `Arrow8`, `Requiredspell9`, `Arrow9`) VALUES
	(1, 1, 1, 'Arcane Specialization', 'BS', 0, 23, 0, 10, 0, 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(2, 1, 2, 'Arcane Barage', 'spec', 0, 18, 0, 10, 0, 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(3, 1, 1, 'Arcane Specialization TEST', 'BS', 2, 23, 0, 10, 0, 2, 'NN', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(4, 1, 3, 'Test Choice', 'spec', 1, 19, 0, 10, 1, 2, 'NW', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(5, 1, 4, 'Ice Floes - Tier 3', 'class', 2, 6, 0, 10, 1, 14, 'N', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(6, 1, 10, 'Arcane Potency - tier 2', 'class', 1, 4, 0, 10, 1, 9, 'N', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(7, 1, 12, 'Improved Counterspell - Tier 2', 'class', 1, 2, 0, 10, 1, 8, 'NW', 9, 'NEE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(8, 1, 7, 'Regeneration - tier 1', 'class', 0, 7, 0, 10, 0, 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(9, 1, 8, 'Focus Magic - tier 1', 'class', 0, 1, 0, 10, 0, 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(10, 1, 9, 'Presence of Mind - tier 1', 'class', 0, 4, 0, 10, 0, 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(11, 1, 13, 'Draining Silence - Tier 3', 'class', 2, 2, 0, 10, 1, 12, 'N', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(12, 1, 14, 'Arcane Chilling - Tier 2', 'class', 1, 6, 0, 10, 1, 9, 'NWW', 7, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(13, 1, 40, 'Temporal Beacon - Tier 3', 'class', 2, 8, 0, 10, 1, 7, 'NNW', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(14, 1, 16, 'Permafrost - Tier 3', 'class', 2, 4, 0, 10, 1, 10, 'NWW', 14, 'NEE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(15, 1, 17, 'Restorating Focus - Tier 3', 'class', 2, 0, 0, 10, 1, 8, 'NNE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(16, 1, 18, 'Reflective / Master Polymorphist - Tier 4', 'class', 3, 3, 0, 10, 1, 13, 'NW', 16, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(17, 1, 19, 'Frozen Core / Playing With Fire - Tier 4', 'class', 3, 5, 0, 10, 1, 4, 'NE', 16, 'NW', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(18, 1, 28, 'Magic Absorption - Tier 5', 'class', 4, 0, 10, 10, 1, 17, 'NN', 13, 'NNEE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(19, 1, 30, 'Netherwind Presence - Tier 6', 'class', 5, 3, 10, 10, 1, 22, 'NW', 23, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(20, 1, 22, 'Sustaining Spells - Tier 5', 'class', 4, 2, 10, 10, 1, 18, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(21, 1, 23, 'Torment the Weak - Tier 5', 'class', 4, 4, 10, 10, 1, 19, 'NE', 18, 'NW', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(22, 1, 24, 'Arcane Fortitude - Tier 5', 'class', 4, 6, 10, 10, 1, 19, 'NW', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(23, 1, 26, 'Prismatic Cloak - Tier 5', 'class', 4, 8, 10, 10, 1, 40, 'NN', 4, 'NNWW', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(24, 1, 15, 'Blinking Shield / Blinking Speed - Tier 6', 'class', 5, 7, 10, 10, 1, 24, 'NW', 26, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(25, 1, 29, 'Student of the Mind - Tier 6', 'class', 5, 1, 10, 10, 1, 28, 'NW', 22, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(26, 1, 31, 'Critical Mass - Tier 6', 'class', 5, 5, 10, 10, 1, 23, 'NW', 24, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(27, 1, 20, 'Evocation - Tier 7', 'class', 6, 1, 10, 10, 1, 29, 'N', 30, 'NEE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(28, 1, 33, 'Icy Veins - Tier 7', 'class', 6, 4, 10, 10, 1, 30, 'NW', 31, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(29, 1, 32, 'Mirror Image - Tier 7', 'class', 6, 7, 10, 10, 1, 31, 'NWW', 15, 'N', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(30, 1, 34, 'Restorative Evocation - Tier 8', 'class', 7, 1, 10, 10, 1, 20, 'N', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(35, 1, 35, 'Rapid Evocation - Tier 8', 'class', 7, 2, 10, 10, 1, 20, 'NW', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(36, 1, 36, 'Shielding Evocation - Tier 9', 'class', 8, 1, 26, 10, 1, 34, 'N', 35, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(37, 1, 37, 'Burning Determination - Tier 10', 'class', 9, 1, 26, 10, 1, 36, 'N', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(38, 1, 38, 'Superior Mana Gem - Tier 8', 'class', 7, 3, 10, 10, 1, 33, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(39, 1, 39, 'Cauterize - Tier 8', 'class', 7, 5, 10, 10, 1, 33, 'NW', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(40, 1, 41, 'Spell Power - Tier 9', 'class', 8, 4, 26, 10, 1, 38, 'NW', 39, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(41, 1, 42, 'Incanters Absorption - Tier 10', 'class', 9, 3, 26, 10, 1, 36, 'NWW', 41, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0'),
	(42, 1, 43, 'Superior Summoning - Tier 8', 'class', 7, 6, 10, 10, 1, 32, 'NE', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0', 0, '0');
/*!40000 ALTER TABLE `aa_talent_slot` ENABLE KEYS */;

-- Dump della struttura di vista acore_characters.aa_vista_talent_slots
-- Creazione di una tabella temporanea per risolvere gli errori di dipendenza della vista
CREATE TABLE `aa_vista_talent_slots` (
	`Class` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Specialization` INT(10) NOT NULL,
	`SpellRank1` INT(10) UNSIGNED NOT NULL,
	`SpellRank2` INT(10) UNSIGNED NOT NULL,
	`SpellRank3` INT(10) UNSIGNED NOT NULL,
	`SpellRank4` INT(10) UNSIGNED NOT NULL,
	`SpellRank5` INT(10) UNSIGNED NOT NULL,
	`Talent_Type` CHAR(100) NULL COLLATE 'utf8_general_ci',
	`Specialization_Type` CHAR(100) NULL COLLATE 'utf8_general_ci',
	`row` INT(10) UNSIGNED NOT NULL,
	`column` INT(10) UNSIGNED NOT NULL,
	`Requiredspell1` INT(10) UNSIGNED NOT NULL,
	`Requiredspell2` INT(10) UNSIGNED NOT NULL,
	`Requiredspell3` INT(10) UNSIGNED NOT NULL,
	`Requiredspell4` INT(10) UNSIGNED NOT NULL,
	`Requiredspell5` INT(10) UNSIGNED NOT NULL,
	`Requiredspell6` INT(10) UNSIGNED NOT NULL,
	`Requiredspell7` INT(10) UNSIGNED NOT NULL,
	`Requiredspell8` INT(10) UNSIGNED NOT NULL,
	`Requiredspell9` INT(10) UNSIGNED NOT NULL,
	`Arrow1` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Arrow2` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Arrow3` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Arrow4` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Arrow5` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Arrow6` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Arrow7` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Arrow8` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`Arrow9` CHAR(50) NOT NULL COLLATE 'utf8_general_ci',
	`MinumumRequiredTalents` INT(10) UNSIGNED NOT NULL,
	`MinimumRequiredLevel` INT(10) UNSIGNED NOT NULL,
	`MinimumSpecificRequired` INT(10) UNSIGNED NOT NULL,
	`Spec_Comment` CHAR(100) NULL COLLATE 'utf8_general_ci',
	`Talent_Comment` CHAR(100) NULL COLLATE 'utf8_general_ci',
	`Slot_Comment` CHAR(100) NULL COLLATE 'utf8_general_ci',
	`SlotID` INT(10) UNSIGNED NOT NULL,
	`IDSpec` INT(10) UNSIGNED NOT NULL,
	`IDTalent` INT(10) UNSIGNED NOT NULL
) ENGINE=MyISAM;

-- Dump della struttura di vista acore_characters.aa_vista_talent_slots
-- Rimozione temporanea di tabella e creazione della struttura finale della vista
DROP TABLE IF EXISTS `aa_vista_talent_slots`;
CREATE ALGORITHM=UNDEFINED SQL SECURITY DEFINER VIEW `aa_vista_talent_slots` AS select `sp`.`Class` AS `Class`,`sp`.`Specialization` AS `Specialization`,`t`.`SpellRank1` AS `SpellRank1`,`t`.`SpellRank2` AS `SpellRank2`,`t`.`SpellRank3` AS `SpellRank3`,`t`.`SpellRank4` AS `SpellRank4`,`t`.`SpellRank5` AS `SpellRank5`,`t`.`Talent_Type` AS `Talent_Type`,`ts`.`Specialization_Type` AS `Specialization_Type`,`ts`.`row` AS `row`,`ts`.`column` AS `column`,`ts`.`Requiredspell1` AS `Requiredspell1`,`ts`.`Requiredspell2` AS `Requiredspell2`,`ts`.`Requiredspell3` AS `Requiredspell3`,`ts`.`Requiredspell4` AS `Requiredspell4`,`ts`.`Requiredspell5` AS `Requiredspell5`,`ts`.`Requiredspell6` AS `Requiredspell6`,`ts`.`Requiredspell7` AS `Requiredspell7`,`ts`.`Requiredspell8` AS `Requiredspell8`,`ts`.`Requiredspell9` AS `Requiredspell9`,`ts`.`Arrow1` AS `Arrow1`,`ts`.`Arrow2` AS `Arrow2`,`ts`.`Arrow3` AS `Arrow3`,`ts`.`Arrow4` AS `Arrow4`,`ts`.`Arrow5` AS `Arrow5`,`ts`.`Arrow6` AS `Arrow6`,`ts`.`Arrow7` AS `Arrow7`,`ts`.`Arrow8` AS `Arrow8`,`ts`.`Arrow9` AS `Arrow9`,`ts`.`MinumumRequiredTalents` AS `MinumumRequiredTalents`,`ts`.`MinimumRequiredLevel` AS `MinimumRequiredLevel`,`ts`.`MinimumSpecificRequired` AS `MinimumSpecificRequired`,`sp`.`Comment` AS `Spec_Comment`,`t`.`Comment` AS `Talent_Comment`,`ts`.`Comment` AS `Slot_Comment`,`ts`.`ID` AS `SlotID`,`ts`.`IDSpec` AS `IDSpec`,`ts`.`IDTalent` AS `IDTalent` from ((`aa_talent_slot` `ts` join `aa_specialization` `sp` on((`sp`.`ID` = `ts`.`IDSpec`))) join `aa_talents` `t` on((`t`.`ID` = `ts`.`IDTalent`)));

/*!40101 SET SQL_MODE=IFNULL(@OLD_SQL_MODE, '') */;
/*!40014 SET FOREIGN_KEY_CHECKS=IFNULL(@OLD_FOREIGN_KEY_CHECKS, 1) */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40111 SET SQL_NOTES=IFNULL(@OLD_SQL_NOTES, 1) */;

-- Affinity talent trees: additive migration for acore_characters (MySQL 8.0).
-- Run ONCE, on a copy of the database first. Requires aa_talents, aaa_custom_specs_backup
-- and (for the check at the bottom) a working aa_vista_talent_slots view.

-- 1. Which affinities each class can choose (shared by all of its specializations)
CREATE TABLE IF NOT EXISTS `aa_affinity` (
  `ID`            int unsigned NOT NULL AUTO_INCREMENT,
  `Class`         char(50)     NOT NULL,
  `SortOrder`     int unsigned NOT NULL DEFAULT '0',
  `Name`          varchar(64)  NOT NULL,
  `AffinitySpell` int unsigned NOT NULL COMMENT 'Marker spell, known = affinity active',
  `Icon`          varchar(128) NOT NULL,
  `Background`    varchar(255) NOT NULL DEFAULT '',
  `Description`   varchar(512) NOT NULL DEFAULT '',
  `MinimumLevel`  int unsigned NOT NULL DEFAULT '10',
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_affinity_name` (`Class`,`Name`),
  UNIQUE KEY `uq_affinity_spell` (`AffinitySpell`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

-- 2. Layout of each affinity tree. Talents themselves stay in aa_talents.
--    Requiredspell1..9 hold aa_talents.ID values (same meaning as in the existing client).
--    Use columns 10-14 (middle of the frame, between the class and spec trees).
CREATE TABLE IF NOT EXISTS `aa_affinity_talent_slot` (
  `ID`         int unsigned NOT NULL AUTO_INCREMENT,
  `IDAffinity` int unsigned NOT NULL,
  `IDTalent`   int unsigned NOT NULL,
  `row`        int unsigned NOT NULL,
  `column`     int unsigned NOT NULL,
  `Requiredspell1` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell2` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell3` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell4` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell5` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell6` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell7` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell8` int unsigned NOT NULL DEFAULT '0',
  `Requiredspell9` int unsigned NOT NULL DEFAULT '0',
  `Arrow1` char(50) NOT NULL DEFAULT '0',
  `Arrow2` char(50) NOT NULL DEFAULT '0',
  `Arrow3` char(50) NOT NULL DEFAULT '0',
  `Arrow4` char(50) NOT NULL DEFAULT '0',
  `Arrow5` char(50) NOT NULL DEFAULT '0',
  `Arrow6` char(50) NOT NULL DEFAULT '0',
  `Arrow7` char(50) NOT NULL DEFAULT '0',
  `Arrow8` char(50) NOT NULL DEFAULT '0',
  `Arrow9` char(50) NOT NULL DEFAULT '0',
  `MinumumRequiredTalents`  int unsigned NOT NULL DEFAULT '0' COMMENT 'Points spent in THIS affinity tree',
  `MinimumRequiredLevel`    int unsigned NOT NULL DEFAULT '10',
  `MinimumSpecificRequired` int unsigned NOT NULL DEFAULT '0',
  `Comment` char(100) DEFAULT NULL,
  PRIMARY KEY (`ID`),
  UNIQUE KEY `uq_affinity_cell` (`IDAffinity`,`row`,`column`),
  CONSTRAINT `fk_affslot_affinity` FOREIGN KEY (`IDAffinity`) REFERENCES `aa_affinity` (`ID`) ON DELETE CASCADE,
  CONSTRAINT `fk_affslot_talent`   FOREIGN KEY (`IDTalent`)   REFERENCES `aa_talents`  (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

-- 3. Same column order (0..31) as aa_vista_talent_slots, so one Lua row parser serves both.
--    Column 1 is the affinity ID instead of the specialization.
CREATE OR REPLACE VIEW `aa_vista_affinity_slots` AS
SELECT a.`Class`, a.`ID` AS `AffinityID`,
       t.`SpellRank1`, t.`SpellRank2`, t.`SpellRank3`, t.`SpellRank4`, t.`SpellRank5`,
       t.`Talent_Type`, 'affinity' AS `Specialization_Type`,
       s.`row`, s.`column`,
       s.`Requiredspell1`, s.`Requiredspell2`, s.`Requiredspell3`, s.`Requiredspell4`, s.`Requiredspell5`,
       s.`Requiredspell6`, s.`Requiredspell7`, s.`Requiredspell8`, s.`Requiredspell9`,
       s.`Arrow1`, s.`Arrow2`, s.`Arrow3`, s.`Arrow4`, s.`Arrow5`,
       s.`Arrow6`, s.`Arrow7`, s.`Arrow8`, s.`Arrow9`,
       s.`MinumumRequiredTalents`, s.`MinimumRequiredLevel`, s.`MinimumSpecificRequired`,
       s.`ID` AS `SlotID`
FROM `aa_affinity_talent_slot` s
JOIN `aa_affinity` a ON a.`ID` = s.`IDAffinity`
JOIN `aa_talents`  t ON t.`ID` = s.`IDTalent`;

-- 4. Persistence: reuse the per-spec backup table, so spec switching restores the affinity too.
--    0 = normal class/spec talent; >0 = affinity marker spell or affinity talent.
ALTER TABLE `aaa_custom_specs_backup`
  ADD COLUMN `AffinityID` int unsigned NOT NULL DEFAULT '0',
  ADD KEY `idx_backup_player_spec` (`Player`,`Specialization`,`AffinityID`);

-- 5. Mage affinities. 92001-92003 are PLACEHOLDERS: create these spells (server + client DBC).
INSERT INTO `aa_affinity` (`Class`,`SortOrder`,`Name`,`AffinitySpell`,`Icon`,`Description`) VALUES
  ('MAGE',1,'Arcane Affinity',92001,'Spell_Holy_MagicalSentry','Arcane affinity'),
  ('MAGE',2,'Fire Affinity',  92002,'Spell_Fire_FireBolt02',   'Fire affinity'),
  ('MAGE',3,'Frost Affinity', 92003,'Spell_Frost_FrostBolt02', 'Frost affinity');

-- Example slot (add a NEW aa_talents row with its own spell IDs first, then use its ID):
-- INSERT INTO `aa_affinity_talent_slot` (`IDAffinity`,`IDTalent`,`row`,`column`) VALUES (1, <new talent ID>, 1, 12);

-- 6. Sanity check, must return no rows: a spell shared between an affinity tree and a class/spec
--    tree would be removed from both when the affinity is forgotten.
SELECT af.`Class`, af.`AffinityID`, x.spell
FROM `aa_vista_affinity_slots` af
JOIN (SELECT `Class`, `SpellRank1` AS spell FROM `aa_vista_talent_slots`
      UNION SELECT `Class`, `SpellRank2` FROM `aa_vista_talent_slots`
      UNION SELECT `Class`, `SpellRank3` FROM `aa_vista_talent_slots`
      UNION SELECT `Class`, `SpellRank4` FROM `aa_vista_talent_slots`
      UNION SELECT `Class`, `SpellRank5` FROM `aa_vista_talent_slots`) x
  ON x.`Class` = af.`Class`
 AND x.spell > 0
 AND x.spell IN (af.`SpellRank1`, af.`SpellRank2`, af.`SpellRank3`, af.`SpellRank4`, af.`SpellRank5`);

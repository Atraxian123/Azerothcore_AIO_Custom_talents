-- Per-specialization talent swaps inside an affinity tree (MySQL 8.0).
-- Run once, AFTER affinity_migration.sql.

-- Every specialization that can hold an affinity needs a row here.
INSERT IGNORE INTO `aa_specialization` (`Class`,`Specialization`,`Comment`) VALUES
  ('Mage',1,'Mage Arcane'), ('Mage',2,'Mage Fire'), ('Mage',3,'Mage Frost');

-- A talent appears once per tree, so prerequisites can be remapped without ambiguity.
ALTER TABLE `aa_affinity_talent_slot` ADD UNIQUE KEY `uq_affinity_talent` (`IDAffinity`,`IDTalent`);

-- "In this spec, this slot holds a different talent." No row = default talent.
CREATE TABLE IF NOT EXISTS `aa_affinity_slot_override` (
  `IDSlot`         int unsigned NOT NULL,
  `Specialization` int unsigned NOT NULL,
  `IDTalent`       int unsigned NOT NULL,
  PRIMARY KEY (`IDSlot`,`Specialization`),
  CONSTRAINT `fk_override_slot`   FOREIGN KEY (`IDSlot`)   REFERENCES `aa_affinity_talent_slot` (`ID`) ON DELETE CASCADE,
  CONSTRAINT `fk_override_talent` FOREIGN KEY (`IDTalent`) REFERENCES `aa_talents` (`ID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;

CREATE OR REPLACE VIEW `aa_vista_affinity_resolved` AS
SELECT s.`ID` AS `SlotID`, s.`IDAffinity`, o.`Specialization`, s.`IDTalent` AS `DefaultTalent`, o.`IDTalent`
FROM `aa_affinity_talent_slot` s
JOIN `aa_affinity_slot_override` o ON o.`IDSlot` = s.`ID`;

-- Columns 0..31 match aa_vista_talent_slots; SlotID and SpecID follow.
-- Load with: WHERE Class = ? AND SpecID = ?
CREATE OR REPLACE VIEW `aa_vista_affinity_slots_by_spec` AS
SELECT a.`Class`, a.`ID` AS `AffinityID`,
       t.`SpellRank1`, t.`SpellRank2`, t.`SpellRank3`, t.`SpellRank4`, t.`SpellRank5`,
       t.`Talent_Type`, 'affinity' AS `Specialization_Type`,
       s.`row`, s.`column`,
       COALESCE(r1.`IDTalent`, s.`Requiredspell1`) AS `Requiredspell1`,
       COALESCE(r2.`IDTalent`, s.`Requiredspell2`) AS `Requiredspell2`,
       COALESCE(r3.`IDTalent`, s.`Requiredspell3`) AS `Requiredspell3`,
       COALESCE(r4.`IDTalent`, s.`Requiredspell4`) AS `Requiredspell4`,
       COALESCE(r5.`IDTalent`, s.`Requiredspell5`) AS `Requiredspell5`,
       COALESCE(r6.`IDTalent`, s.`Requiredspell6`) AS `Requiredspell6`,
       COALESCE(r7.`IDTalent`, s.`Requiredspell7`) AS `Requiredspell7`,
       COALESCE(r8.`IDTalent`, s.`Requiredspell8`) AS `Requiredspell8`,
       COALESCE(r9.`IDTalent`, s.`Requiredspell9`) AS `Requiredspell9`,
       s.`Arrow1`, s.`Arrow2`, s.`Arrow3`, s.`Arrow4`, s.`Arrow5`, s.`Arrow6`, s.`Arrow7`, s.`Arrow8`, s.`Arrow9`,
       s.`MinumumRequiredTalents`, s.`MinimumRequiredLevel`, s.`MinimumSpecificRequired`,
       s.`ID` AS `SlotID`, sp.`Specialization` AS `SpecID`
FROM `aa_affinity_talent_slot` s
JOIN `aa_affinity` a ON a.`ID` = s.`IDAffinity`
JOIN `aa_specialization` sp ON sp.`Class` = a.`Class`
LEFT JOIN `aa_affinity_slot_override` o ON o.`IDSlot` = s.`ID` AND o.`Specialization` = sp.`Specialization`
JOIN `aa_talents` t ON t.`ID` = COALESCE(o.`IDTalent`, s.`IDTalent`)
LEFT JOIN `aa_vista_affinity_resolved` r1 ON r1.`IDAffinity`=s.`IDAffinity` AND r1.`Specialization`=sp.`Specialization` AND r1.`DefaultTalent`=s.`Requiredspell1`
LEFT JOIN `aa_vista_affinity_resolved` r2 ON r2.`IDAffinity`=s.`IDAffinity` AND r2.`Specialization`=sp.`Specialization` AND r2.`DefaultTalent`=s.`Requiredspell2`
LEFT JOIN `aa_vista_affinity_resolved` r3 ON r3.`IDAffinity`=s.`IDAffinity` AND r3.`Specialization`=sp.`Specialization` AND r3.`DefaultTalent`=s.`Requiredspell3`
LEFT JOIN `aa_vista_affinity_resolved` r4 ON r4.`IDAffinity`=s.`IDAffinity` AND r4.`Specialization`=sp.`Specialization` AND r4.`DefaultTalent`=s.`Requiredspell4`
LEFT JOIN `aa_vista_affinity_resolved` r5 ON r5.`IDAffinity`=s.`IDAffinity` AND r5.`Specialization`=sp.`Specialization` AND r5.`DefaultTalent`=s.`Requiredspell5`
LEFT JOIN `aa_vista_affinity_resolved` r6 ON r6.`IDAffinity`=s.`IDAffinity` AND r6.`Specialization`=sp.`Specialization` AND r6.`DefaultTalent`=s.`Requiredspell6`
LEFT JOIN `aa_vista_affinity_resolved` r7 ON r7.`IDAffinity`=s.`IDAffinity` AND r7.`Specialization`=sp.`Specialization` AND r7.`DefaultTalent`=s.`Requiredspell7`
LEFT JOIN `aa_vista_affinity_resolved` r8 ON r8.`IDAffinity`=s.`IDAffinity` AND r8.`Specialization`=sp.`Specialization` AND r8.`DefaultTalent`=s.`Requiredspell8`
LEFT JOIN `aa_vista_affinity_resolved` r9 ON r9.`IDAffinity`=s.`IDAffinity` AND r9.`Specialization`=sp.`Specialization` AND r9.`DefaultTalent`=s.`Requiredspell9`;

-- Sanity check, must return no rows: affinity spell also used by the same spec's class/spec tree.
SELECT af.`Class`, af.`SpecID`, af.`AffinityID`, x.spell
FROM `aa_vista_affinity_slots_by_spec` af
JOIN (SELECT `Class`, `Specialization`, `SpellRank1` AS spell FROM `aa_vista_talent_slots`
      UNION SELECT `Class`, `Specialization`, `SpellRank2` AS spell FROM `aa_vista_talent_slots`
      UNION SELECT `Class`, `Specialization`, `SpellRank3` AS spell FROM `aa_vista_talent_slots`
      UNION SELECT `Class`, `Specialization`, `SpellRank4` AS spell FROM `aa_vista_talent_slots`
      UNION SELECT `Class`, `Specialization`, `SpellRank5` AS spell FROM `aa_vista_talent_slots`) x
  ON x.`Class` = af.`Class` AND x.`Specialization` = af.`SpecID` AND x.spell > 0
 AND x.spell IN (af.`SpellRank1`, af.`SpellRank2`, af.`SpellRank3`, af.`SpellRank4`, af.`SpellRank5`);

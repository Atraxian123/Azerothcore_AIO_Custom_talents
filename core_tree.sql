-- Core talent tree stored once, as specialization 0 (acore_characters, MySQL 8.0).
-- Run ONCE, with the worldserver stopped, before using patch 026. Back up the database first.
--
-- STEP 1 (read-only): do all specializations of a class have the same class tree?
-- Per class, every row should show the same n and chk. If they differ, only the tree of the
-- LOWEST specialization is kept; the others' class talents are deleted. Decide before running.
SELECT sp.`Class`, sp.`Specialization`, COUNT(*) AS n,
       SUM(s.`IDTalent` * 1009 + s.`row` * 101 + s.`column` * 7 + s.`MinumumRequiredTalents`) AS chk
FROM `aa_talent_slot` s
JOIN `aa_specialization` sp ON sp.`ID` = s.`IDSpec`
WHERE s.`Specialization_Type` = 'class' AND sp.`Specialization` > 0
GROUP BY sp.`Class`, sp.`Specialization`
ORDER BY sp.`Class`, sp.`Specialization`;

-- STEP 2: one core row per class in aa_specialization (Specialization = 0)
INSERT IGNORE INTO `aa_specialization` (`Class`, `Specialization`, `Comment`)
SELECT DISTINCT `Class`, 0, 'Core talents' FROM `aa_specialization` WHERE `Specialization` > 0;

-- STEP 3: copy the lowest specialization's class talents into the core tree
INSERT INTO `aa_talent_slot`
  (`IDSpec`, `IDTalent`, `Comment`, `Specialization_Type`, `row`, `column`,
   `MinumumRequiredTalents`, `MinimumRequiredLevel`, `MinimumSpecificRequired`,
   `Requiredspell1`, `Arrow1`, `Requiredspell2`, `Arrow2`, `Requiredspell3`, `Arrow3`,
   `Requiredspell4`, `Arrow4`, `Requiredspell5`, `Arrow5`, `Requiredspell6`, `Arrow6`,
   `Requiredspell7`, `Arrow7`, `Requiredspell8`, `Arrow8`, `Requiredspell9`, `Arrow9`)
SELECT core.`ID`, s.`IDTalent`, s.`Comment`, s.`Specialization_Type`, s.`row`, s.`column`,
   s.`MinumumRequiredTalents`, s.`MinimumRequiredLevel`, s.`MinimumSpecificRequired`,
   s.`Requiredspell1`, s.`Arrow1`, s.`Requiredspell2`, s.`Arrow2`, s.`Requiredspell3`, s.`Arrow3`,
   s.`Requiredspell4`, s.`Arrow4`, s.`Requiredspell5`, s.`Arrow5`, s.`Requiredspell6`, s.`Arrow6`,
   s.`Requiredspell7`, s.`Arrow7`, s.`Requiredspell8`, s.`Arrow8`, s.`Requiredspell9`, s.`Arrow9`
FROM `aa_talent_slot` s
JOIN `aa_specialization` sp ON sp.`ID` = s.`IDSpec`
JOIN `aa_specialization` core ON core.`Class` = sp.`Class` AND core.`Specialization` = 0
WHERE s.`Specialization_Type` = 'class'
  AND sp.`Specialization` = (SELECT MIN(x.`Specialization`) FROM `aa_specialization` x
                             WHERE x.`Class` = sp.`Class` AND x.`Specialization` > 0)
  AND NOT EXISTS (SELECT 1 FROM `aa_talent_slot` c WHERE c.`IDSpec` = core.`ID` AND c.`Specialization_Type` = 'class');

-- STEP 4: the per-specialization copies are no longer needed
DELETE FROM `aa_talent_slot`
WHERE `Specialization_Type` = 'class'
  AND `IDSpec` IN (SELECT `ID` FROM `aa_specialization` WHERE `Specialization` > 0);

-- STEP 5: affinity trees are built per real specialization only, not for the core row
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
JOIN `aa_specialization` sp ON sp.`Class` = a.`Class` AND sp.`Specialization` > 0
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

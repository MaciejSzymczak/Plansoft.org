--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.12.16', 'INSTALLED');
commit;

-- =====================================================================
-- 2026.12.16 - records without an organizational unit
-- =====================================================================
-- The window "Uprawnienia do obiektow" (UFPlannerPermissions) lists subjects, lecturers, groups and rooms
-- joined with ORG_UNITS (ORGUNI_ID = ORG_UNITS.ID). A record with an empty ORGUNI_ID, or with a unit which
-- no longer exists, was not listed at all - its permissions could not be set.
-- Such records get the unit SELECT MIN(id) FROM org_units. Records with id <= 0 (technical) are not changed.
-- Periods, forms and roles are not joined with ORG_UNITS there - not affected.
-- Safe to run more than once. No units at all in ORG_UNITS - nothing is changed (only a note).
-- =====================================================================

SET SERVEROUTPUT ON

DECLARE
  v_unit org_units.id%TYPE;
  PROCEDURE fix(p_table VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE
      'UPDATE ' || p_table || ' t SET t.orguni_id = :u' ||
      ' WHERE t.id > 0' ||
      '   AND (t.orguni_id IS NULL OR NOT EXISTS (SELECT 1 FROM org_units o WHERE o.id = t.orguni_id))'
      USING v_unit;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_table, 10) || SQL%ROWCOUNT || ' records got the unit ' || v_unit);
  END;
BEGIN
  SELECT MIN(id) INTO v_unit FROM org_units;
  IF v_unit IS NULL THEN
    DBMS_OUTPUT.PUT_LINE('No organizational units in ORG_UNITS - nothing changed.');
    RETURN;
  END IF;
  fix('SUBJECTS');
  fix('LECTURERS');
  fix('GROUPS');
  fix('ROOMS');
  COMMIT;
END;
/

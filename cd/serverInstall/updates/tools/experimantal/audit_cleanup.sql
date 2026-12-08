SET SERVEROUTPUT ON

BEGIN
  DBMS_AUDIT_MGMT.CLEAN_AUDIT_TRAIL(
    audit_trail_type        => DBMS_AUDIT_MGMT.AUDIT_TRAIL_UNIFIED,
    use_last_arch_timestamp => FALSE);
  DBMS_OUTPUT.PUT_LINE('Unified audit trail purged.');
END;
/

BEGIN
  DBMS_SQLSET.DELETE_SQLSET(sqlset_name => 'SYS_AUTO_STS', sqlset_owner => 'SYS');
  DBMS_AUTO_TASK_ADMIN.DISABLE(client_name => 'Auto STS Capture Task',
                               operation   => NULL,
                               window_name => NULL);
END;
/

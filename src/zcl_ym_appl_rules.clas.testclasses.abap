CLASS ltcl_appl_rules DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS yesterday TYPE d VALUE '20260309'.
    CONSTANTS today TYPE d VALUE '20260310'.
    CONSTANTS tomorrow TYPE d VALUE '20260311'.
    CONSTANTS no_date TYPE d VALUE '00000000'.

    DATA cut TYPE REF TO zcl_ym_appl_rules.

    METHODS setup.

    METHODS position_filled FOR TESTING.
    METHODS position_empty FOR TESTING.
    METHODS position_only_spaces FOR TESTING.

    METHODS salary_empty FOR TESTING.
    METHODS salary_with_currency FOR TESTING.
    METHODS salary_negative FOR TESTING.
    METHODS salary_without_currency FOR TESTING.

    METHODS email_empty FOR TESTING.
    METHODS email_valid FOR TESTING.
    METHODS email_with_subdomain FOR TESTING.
    METHODS email_without_at FOR TESTING.
    METHODS email_without_domain_ending FOR TESTING.
    METHODS email_with_space FOR TESTING.

    METHODS job_url_empty FOR TESTING.
    METHODS job_url_http FOR TESTING.
    METHODS job_url_https_uppercase FOR TESTING.
    METHODS job_url_without_protocol FOR TESTING.
    METHODS job_url_other_protocol FOR TESTING.

    METHODS submitted_on_defaults_to_today FOR TESTING.
    METHODS submitted_on_keeps_input FOR TESTING.
    METHODS submitted_today FOR TESTING.
    METHODS submitted_in_past FOR TESTING.
    METHODS submitted_in_future FOR TESTING.

    METHODS interview_complete FOR TESTING.
    METHODS interview_date_missing FOR TESTING.
    METHODS interview_type_missing FOR TESTING.

    METHODS interview_today FOR TESTING.
    METHODS interview_in_past_warns FOR TESTING.
    METHODS interview_before_application FOR TESTING.
    METHODS interview_without_date FOR TESTING.

    METHODS offer_without_interview FOR TESTING.
    METHODS offer_without_positive_result FOR TESTING.
    METHODS offer_with_positive_result FOR TESTING.

    METHODS assert_finding
      IMPORTING
        findings TYPE zcl_ym_appl_rules=>tt_findings
        number   TYPE symsgno
        severity TYPE symsgty DEFAULT zcl_ym_appl_rules=>severity-error
        value    TYPE string OPTIONAL.
ENDCLASS.


CLASS ltcl_appl_rules IMPLEMENTATION.

  METHOD setup.
    cut = NEW #( ).
  ENDMETHOD.

  METHOD position_filled.
    cl_abap_unit_assert=>assert_initial( cut->check_position( 'Junior ABAP Developer' ) ).
  ENDMETHOD.

  METHOD position_empty.
    assert_finding( findings = cut->check_position( `` )
                    number   = '003' ).
  ENDMETHOD.

  METHOD position_only_spaces.
    assert_finding( findings = cut->check_position( `   ` )
                    number   = '003' ).
  ENDMETHOD.

  METHOD salary_empty.
    cl_abap_unit_assert=>assert_initial( cut->check_salary( amount   = 0
                                                            currency = '' ) ).
  ENDMETHOD.

  METHOD salary_with_currency.
    cl_abap_unit_assert=>assert_initial( cut->check_salary( amount   = 50000
                                                            currency = 'EUR' ) ).
  ENDMETHOD.

  METHOD salary_negative.
    assert_finding( findings = cut->check_salary( amount   = -1
                                                  currency = 'EUR' )
                    number   = '004' ).
  ENDMETHOD.

  METHOD salary_without_currency.
    assert_finding( findings = cut->check_salary( amount   = 50000
                                                  currency = '' )
                    number   = '004' ).
  ENDMETHOD.

  METHOD email_empty.
    cl_abap_unit_assert=>assert_initial( cut->check_email( `` ) ).
  ENDMETHOD.

  METHOD email_valid.
    cl_abap_unit_assert=>assert_initial( cut->check_email( `a@b.de` ) ).
  ENDMETHOD.

  METHOD email_with_subdomain.
    cl_abap_unit_assert=>assert_initial( cut->check_email( `max.muster@jobs.example.com` ) ).
  ENDMETHOD.

  METHOD email_without_at.
    assert_finding( findings = cut->check_email( `abc` )
                    number   = '005'
                    value    = `abc` ).
  ENDMETHOD.

  METHOD email_without_domain_ending.
    assert_finding( findings = cut->check_email( `max@example` )
                    number   = '005'
                    value    = `max@example` ).
  ENDMETHOD.

  METHOD email_with_space.
    assert_finding( findings = cut->check_email( `max muster@example.com` )
                    number   = '005'
                    value    = `max muster@example.com` ).
  ENDMETHOD.

  METHOD job_url_empty.
    cl_abap_unit_assert=>assert_initial( cut->check_job_url( `` ) ).
  ENDMETHOD.

  METHOD job_url_http.
    cl_abap_unit_assert=>assert_initial( cut->check_job_url( `http://example.com/job/1` ) ).
  ENDMETHOD.

  METHOD job_url_https_uppercase.
    cl_abap_unit_assert=>assert_initial( cut->check_job_url( `HTTPS://example.com/job/1` ) ).
  ENDMETHOD.

  METHOD job_url_without_protocol.
    assert_finding( findings = cut->check_job_url( `www.example.com` )
                    number   = '007' ).
  ENDMETHOD.

  METHOD job_url_other_protocol.
    assert_finding( findings = cut->check_job_url( `ftp://example.com` )
                    number   = '007' ).
  ENDMETHOD.

  METHOD submitted_on_defaults_to_today.
    cl_abap_unit_assert=>assert_equals( act = cut->determine_submitted_on( requested = no_date
                                                                           today     = today )
                                        exp = today ).
  ENDMETHOD.

  METHOD submitted_on_keeps_input.
    cl_abap_unit_assert=>assert_equals( act = cut->determine_submitted_on( requested = yesterday
                                                                           today     = today )
                                        exp = yesterday ).
  ENDMETHOD.

  METHOD submitted_today.
    cl_abap_unit_assert=>assert_initial( cut->check_submitted_on( submitted_on = today
                                                                  today        = today ) ).
  ENDMETHOD.

  METHOD submitted_in_past.
    cl_abap_unit_assert=>assert_initial( cut->check_submitted_on( submitted_on = yesterday
                                                                  today        = today ) ).
  ENDMETHOD.

  METHOD submitted_in_future.
    assert_finding( findings = cut->check_submitted_on( submitted_on = tomorrow
                                                        today        = today )
                    number   = '014'
                    value    = `11.03.2026` ).
  ENDMETHOD.

  METHOD interview_complete.
    cl_abap_unit_assert=>assert_initial( cut->check_interview_complete( interview_date = today
                                                                        interview_type = 'V' ) ).
  ENDMETHOD.

  METHOD interview_date_missing.
    assert_finding( findings = cut->check_interview_complete( interview_date = no_date
                                                              interview_type = 'V' )
                    number   = '015' ).
  ENDMETHOD.

  METHOD interview_type_missing.
    assert_finding( findings = cut->check_interview_complete( interview_date = today
                                                              interview_type = '' )
                    number   = '015' ).
  ENDMETHOD.

  METHOD interview_today.
    cl_abap_unit_assert=>assert_initial( cut->check_interview_date( interview_date = today
                                                                    submitted_on   = today
                                                                    today          = today ) ).
  ENDMETHOD.

  METHOD interview_in_past_warns.
    assert_finding( findings = cut->check_interview_date( interview_date = yesterday
                                                          submitted_on   = yesterday
                                                          today          = today )
                    number   = '008'
                    severity = zcl_ym_appl_rules=>severity-warning
                    value    = `09.03.2026` ).
  ENDMETHOD.

  METHOD interview_before_application.
    assert_finding( findings = cut->check_interview_date( interview_date = yesterday
                                                          submitted_on   = today
                                                          today          = today )
                    number   = '009'
                    value    = `10.03.2026` ).
  ENDMETHOD.

  METHOD interview_without_date.
    cl_abap_unit_assert=>assert_initial( cut->check_interview_date( interview_date = no_date
                                                                    submitted_on   = today
                                                                    today          = today ) ).
  ENDMETHOD.

  METHOD offer_without_interview.
    assert_finding( findings = cut->check_offer( VALUE #( ) )
                    number   = '006' ).
  ENDMETHOD.

  METHOD offer_without_positive_result.
    assert_finding( findings = cut->check_offer( VALUE #( ( zcl_ym_appl_rules=>interview_result-open )
                                                          ( zcl_ym_appl_rules=>interview_result-negative ) ) )
                    number   = '006' ).
  ENDMETHOD.

  METHOD offer_with_positive_result.
    cl_abap_unit_assert=>assert_initial(
      cut->check_offer( VALUE #( ( zcl_ym_appl_rules=>interview_result-negative )
                                 ( zcl_ym_appl_rules=>interview_result-positive ) ) ) ).
  ENDMETHOD.

  METHOD assert_finding.
    cl_abap_unit_assert=>assert_equals(
      act = findings
      exp = VALUE zcl_ym_appl_rules=>tt_findings( ( number   = number
                                                    severity = severity
                                                    value    = value ) ) ).
  ENDMETHOD.

ENDCLASS.

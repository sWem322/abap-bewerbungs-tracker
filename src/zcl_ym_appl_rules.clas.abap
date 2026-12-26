"! Input checks for applications and interviews.
"! The class reads no database and no system date, so every rule can be unit tested.
"! An empty result means that the check passed.
CLASS zcl_ym_appl_rules DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES ty_amount TYPE p LENGTH 8 DECIMALS 2.
    TYPES ty_currency TYPE c LENGTH 5.
    TYPES ty_interview_type TYPE c LENGTH 1.
    TYPES ty_interview_result TYPE c LENGTH 1.
    TYPES tt_interview_results TYPE STANDARD TABLE OF ty_interview_result WITH EMPTY KEY.

    TYPES:
      "! One violated rule: message number and severity plus the value for placeholder 1
      BEGIN OF ty_finding,
        number   TYPE symsgno,
        severity TYPE symsgty,
        value    TYPE string,
      END OF ty_finding.
    TYPES tt_findings TYPE STANDARD TABLE OF ty_finding WITH EMPTY KEY.

    CONSTANTS:
      BEGIN OF message,
        position_missing     TYPE symsgno VALUE '003',
        salary_invalid       TYPE symsgno VALUE '004',
        email_invalid        TYPE symsgno VALUE '005',
        offer_too_early      TYPE symsgno VALUE '006',
        job_url_invalid      TYPE symsgno VALUE '007',
        interview_in_past    TYPE symsgno VALUE '008',
        interview_too_early  TYPE symsgno VALUE '009',
        submitted_in_future  TYPE symsgno VALUE '014',
        interview_incomplete TYPE symsgno VALUE '015',
      END OF message.

    CONSTANTS:
      BEGIN OF severity,
        error   TYPE symsgty VALUE 'E',
        warning TYPE symsgty VALUE 'W',
      END OF severity.

    CONSTANTS:
      BEGIN OF interview_result,
        open     TYPE ty_interview_result VALUE 'O',
        positive TYPE ty_interview_result VALUE 'P',
        negative TYPE ty_interview_result VALUE 'N',
      END OF interview_result.

    "! The job title is mandatory, blanks alone are not enough.
    METHODS check_position
      IMPORTING
        position_title TYPE csequence
      RETURNING
        VALUE(result)  TYPE tt_findings.

    "! The amount must not be negative and needs a currency.
    METHODS check_salary
      IMPORTING
        amount        TYPE ty_amount
        currency      TYPE ty_currency
      RETURNING
        VALUE(result) TYPE tt_findings.

    "! The e-mail address is optional.
    METHODS check_email
      IMPORTING
        email         TYPE csequence
      RETURNING
        VALUE(result) TYPE tt_findings.

    "! The link is optional.
    METHODS check_job_url
      IMPORTING
        job_url       TYPE csequence
      RETURNING
        VALUE(result) TYPE tt_findings.

    "! Uses today if the user did not enter a date.
    METHODS determine_submitted_on
      IMPORTING
        requested     TYPE d
        today         TYPE d
      RETURNING
        VALUE(result) TYPE d.

    "! An application cannot be submitted in the future.
    METHODS check_submitted_on
      IMPORTING
        submitted_on  TYPE d
        today         TYPE d
      RETURNING
        VALUE(result) TYPE tt_findings.

    "! Date and type of an interview are mandatory.
    METHODS check_interview_complete
      IMPORTING
        interview_date TYPE d
        interview_type TYPE ty_interview_type
      RETURNING
        VALUE(result)  TYPE tt_findings.

    "! Error if the interview is before the application, warning if it is in the past.
    METHODS check_interview_date
      IMPORTING
        interview_date TYPE d
        submitted_on   TYPE d
        today          TYPE d
      RETURNING
        VALUE(result)  TYPE tt_findings.

    "! An offer needs at least one positive interview.
    METHODS check_offer
      IMPORTING
        interview_results TYPE tt_interview_results
      RETURNING
        VALUE(result)     TYPE tt_findings.

  PRIVATE SECTION.
    METHODS format_date
      IMPORTING
        date          TYPE d
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.



CLASS zcl_ym_appl_rules IMPLEMENTATION.

  METHOD check_position.
    IF condense( position_title ) = ``.
      result = VALUE #( ( number   = message-position_missing
                          severity = severity-error ) ).
    ENDIF.
  ENDMETHOD.


  METHOD check_salary.
    IF amount < 0 OR ( amount > 0 AND currency IS INITIAL ).
      result = VALUE #( ( number   = message-salary_invalid
                          severity = severity-error ) ).
    ENDIF.
  ENDMETHOD.


  METHOD check_email.
    DATA(address) = condense( email ).
    IF address = ``.
      RETURN.
    ENDIF.

    IF NOT matches( val  = address
                    pcre = `[^@\s]+@([^@\s.]+\.)+[^@\s.]{2,}` ).
      result = VALUE #( ( number   = message-email_invalid
                          severity = severity-error
                          value    = address ) ).
    ENDIF.
  ENDMETHOD.


  METHOD check_job_url.
    DATA(url) = condense( job_url ).
    IF url = ``.
      RETURN.
    ENDIF.

    IF NOT matches( val  = to_lower( url )
                    pcre = `https?://\S+` ).
      result = VALUE #( ( number   = message-job_url_invalid
                          severity = severity-error ) ).
    ENDIF.
  ENDMETHOD.


  METHOD determine_submitted_on.
    result = COND #( WHEN requested IS INITIAL THEN today
                     ELSE requested ).
  ENDMETHOD.


  METHOD check_submitted_on.
    IF submitted_on > today.
      result = VALUE #( ( number   = message-submitted_in_future
                          severity = severity-error
                          value    = format_date( submitted_on ) ) ).
    ENDIF.
  ENDMETHOD.


  METHOD check_interview_complete.
    IF interview_date IS INITIAL OR interview_type IS INITIAL.
      result = VALUE #( ( number   = message-interview_incomplete
                          severity = severity-error ) ).
    ENDIF.
  ENDMETHOD.


  METHOD check_interview_date.
    IF interview_date IS INITIAL.
      RETURN.
    ENDIF.

    IF interview_date < submitted_on.
      result = VALUE #( ( number   = message-interview_too_early
                          severity = severity-error
                          value    = format_date( submitted_on ) ) ).
    ELSEIF interview_date < today.
      result = VALUE #( ( number   = message-interview_in_past
                          severity = severity-warning
                          value    = format_date( interview_date ) ) ).
    ENDIF.
  ENDMETHOD.


  METHOD check_offer.
    IF NOT line_exists( interview_results[ table_line = interview_result-positive ] ).
      result = VALUE #( ( number   = message-offer_too_early
                          severity = severity-error ) ).
    ENDIF.
  ENDMETHOD.


  METHOD format_date.
    result = |{ date+6(2) }.{ date+4(2) }.{ date(4) }|.
  ENDMETHOD.

ENDCLASS.

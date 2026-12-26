CLASS ltcl_appl_status DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS unknown_status TYPE zcl_ym_appl_status=>ty_status VALUE 'X'.

    DATA cut TYPE REF TO zcl_ym_appl_status.

    METHODS setup.

    METHODS submit_draft FOR TESTING RAISING cx_static_check.
    METHODS withdraw_draft FOR TESTING RAISING cx_static_check.
    METHODS invite_submitted FOR TESTING RAISING cx_static_check.
    METHODS reject_submitted FOR TESTING RAISING cx_static_check.
    METHODS withdraw_submitted FOR TESTING RAISING cx_static_check.
    METHODS invite_next_round FOR TESTING RAISING cx_static_check.
    METHODS offer_invited FOR TESTING RAISING cx_static_check.
    METHODS reject_invited FOR TESTING RAISING cx_static_check.
    METHODS withdraw_invited FOR TESTING RAISING cx_static_check.

    METHODS submit_twice_forbidden FOR TESTING.
    METHODS offer_submitted_forbidden FOR TESTING.
    METHODS invite_draft_forbidden FOR TESTING.
    METHODS final_statuses_have_no_action FOR TESTING.
    METHODS unknown_action_forbidden FOR TESTING.

    METHODS open_statuses_not_final FOR TESTING.
    METHODS offered_is_final FOR TESTING.
    METHODS rejected_is_final FOR TESTING.
    METHODS withdrawn_is_final FOR TESTING.
    METHODS unknown_status_not_final FOR TESTING.

    METHODS actions_of_draft FOR TESTING.
    METHODS actions_of_submitted FOR TESTING.
    METHODS actions_of_invited FOR TESTING.
    METHODS actions_of_unknown_status FOR TESTING.

    METHODS exception_has_details FOR TESTING.

    METHODS assert_transition
      IMPORTING
        status   TYPE zcl_ym_appl_status=>ty_status
        action   TYPE zcl_ym_appl_status=>ty_action
        expected TYPE zcl_ym_appl_status=>ty_status
      RAISING
        cx_static_check.

    METHODS assert_forbidden
      IMPORTING
        status TYPE zcl_ym_appl_status=>ty_status
        action TYPE zcl_ym_appl_status=>ty_action.
ENDCLASS.


CLASS ltcl_appl_status IMPLEMENTATION.

  METHOD setup.
    cut = NEW #( ).
  ENDMETHOD.

  METHOD submit_draft.
    assert_transition( status   = zcl_ym_appl_status=>status-draft
                       action   = zcl_ym_appl_status=>action-submit
                       expected = zcl_ym_appl_status=>status-submitted ).
  ENDMETHOD.

  METHOD withdraw_draft.
    assert_transition( status   = zcl_ym_appl_status=>status-draft
                       action   = zcl_ym_appl_status=>action-withdraw
                       expected = zcl_ym_appl_status=>status-withdrawn ).
  ENDMETHOD.

  METHOD invite_submitted.
    assert_transition( status   = zcl_ym_appl_status=>status-submitted
                       action   = zcl_ym_appl_status=>action-invite
                       expected = zcl_ym_appl_status=>status-invited ).
  ENDMETHOD.

  METHOD reject_submitted.
    assert_transition( status   = zcl_ym_appl_status=>status-submitted
                       action   = zcl_ym_appl_status=>action-reject
                       expected = zcl_ym_appl_status=>status-rejected ).
  ENDMETHOD.

  METHOD withdraw_submitted.
    assert_transition( status   = zcl_ym_appl_status=>status-submitted
                       action   = zcl_ym_appl_status=>action-withdraw
                       expected = zcl_ym_appl_status=>status-withdrawn ).
  ENDMETHOD.

  METHOD invite_next_round.
    assert_transition( status   = zcl_ym_appl_status=>status-invited
                       action   = zcl_ym_appl_status=>action-invite
                       expected = zcl_ym_appl_status=>status-invited ).
  ENDMETHOD.

  METHOD offer_invited.
    assert_transition( status   = zcl_ym_appl_status=>status-invited
                       action   = zcl_ym_appl_status=>action-offer
                       expected = zcl_ym_appl_status=>status-offered ).
  ENDMETHOD.

  METHOD reject_invited.
    assert_transition( status   = zcl_ym_appl_status=>status-invited
                       action   = zcl_ym_appl_status=>action-reject
                       expected = zcl_ym_appl_status=>status-rejected ).
  ENDMETHOD.

  METHOD withdraw_invited.
    assert_transition( status   = zcl_ym_appl_status=>status-invited
                       action   = zcl_ym_appl_status=>action-withdraw
                       expected = zcl_ym_appl_status=>status-withdrawn ).
  ENDMETHOD.

  METHOD submit_twice_forbidden.
    assert_forbidden( status = zcl_ym_appl_status=>status-submitted
                      action = zcl_ym_appl_status=>action-submit ).
  ENDMETHOD.

  METHOD offer_submitted_forbidden.
    assert_forbidden( status = zcl_ym_appl_status=>status-submitted
                      action = zcl_ym_appl_status=>action-offer ).
  ENDMETHOD.

  METHOD invite_draft_forbidden.
    assert_forbidden( status = zcl_ym_appl_status=>status-draft
                      action = zcl_ym_appl_status=>action-invite ).
  ENDMETHOD.

  METHOD final_statuses_have_no_action.
    cl_abap_unit_assert=>assert_initial( cut->get_allowed_actions( zcl_ym_appl_status=>status-offered ) ).
    cl_abap_unit_assert=>assert_initial( cut->get_allowed_actions( zcl_ym_appl_status=>status-rejected ) ).
    cl_abap_unit_assert=>assert_initial( cut->get_allowed_actions( zcl_ym_appl_status=>status-withdrawn ) ).
  ENDMETHOD.

  METHOD unknown_action_forbidden.
    assert_forbidden( status = zcl_ym_appl_status=>status-draft
                      action = 'UNKNOWN' ).
  ENDMETHOD.

  METHOD open_statuses_not_final.
    cl_abap_unit_assert=>assert_false( cut->is_final( zcl_ym_appl_status=>status-draft ) ).
    cl_abap_unit_assert=>assert_false( cut->is_final( zcl_ym_appl_status=>status-submitted ) ).
    cl_abap_unit_assert=>assert_false( cut->is_final( zcl_ym_appl_status=>status-invited ) ).
  ENDMETHOD.

  METHOD offered_is_final.
    cl_abap_unit_assert=>assert_true( cut->is_final( zcl_ym_appl_status=>status-offered ) ).
  ENDMETHOD.

  METHOD rejected_is_final.
    cl_abap_unit_assert=>assert_true( cut->is_final( zcl_ym_appl_status=>status-rejected ) ).
  ENDMETHOD.

  METHOD withdrawn_is_final.
    cl_abap_unit_assert=>assert_true( cut->is_final( zcl_ym_appl_status=>status-withdrawn ) ).
  ENDMETHOD.

  METHOD unknown_status_not_final.
    cl_abap_unit_assert=>assert_false( cut->is_final( unknown_status ) ).
  ENDMETHOD.

  METHOD actions_of_draft.
    cl_abap_unit_assert=>assert_equals(
      act = cut->get_allowed_actions( zcl_ym_appl_status=>status-draft )
      exp = VALUE zcl_ym_appl_status=>tt_actions( ( zcl_ym_appl_status=>action-submit )
                                                  ( zcl_ym_appl_status=>action-withdraw ) ) ).
  ENDMETHOD.

  METHOD actions_of_submitted.
    cl_abap_unit_assert=>assert_equals(
      act = cut->get_allowed_actions( zcl_ym_appl_status=>status-submitted )
      exp = VALUE zcl_ym_appl_status=>tt_actions( ( zcl_ym_appl_status=>action-invite )
                                                  ( zcl_ym_appl_status=>action-reject )
                                                  ( zcl_ym_appl_status=>action-withdraw ) ) ).
  ENDMETHOD.

  METHOD actions_of_invited.
    cl_abap_unit_assert=>assert_equals(
      act = cut->get_allowed_actions( zcl_ym_appl_status=>status-invited )
      exp = VALUE zcl_ym_appl_status=>tt_actions( ( zcl_ym_appl_status=>action-invite )
                                                  ( zcl_ym_appl_status=>action-offer )
                                                  ( zcl_ym_appl_status=>action-reject )
                                                  ( zcl_ym_appl_status=>action-withdraw ) ) ).
  ENDMETHOD.

  METHOD actions_of_unknown_status.
    cl_abap_unit_assert=>assert_initial( cut->get_allowed_actions( unknown_status ) ).
  ENDMETHOD.

  METHOD exception_has_details.
    TRY.
        cut->get_next_status( status = zcl_ym_appl_status=>status-rejected
                              action = zcl_ym_appl_status=>action-invite ).
        cl_abap_unit_assert=>fail( 'Exception expected' ).
      CATCH zcx_ym_invalid_transition INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( act = error->status
                                            exp = zcl_ym_appl_status=>status-rejected ).
        cl_abap_unit_assert=>assert_equals( act = error->action
                                            exp = zcl_ym_appl_status=>action-invite ).
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key-msgid
                                            exp = 'ZYM_BEWERBUNG' ).
        cl_abap_unit_assert=>assert_equals( act = error->if_t100_message~t100key-msgno
                                            exp = '001' ).
    ENDTRY.
  ENDMETHOD.

  METHOD assert_transition.
    cl_abap_unit_assert=>assert_true( cut->is_allowed( status = status
                                                       action = action ) ).
    cl_abap_unit_assert=>assert_equals( act = cut->get_next_status( status = status
                                                                    action = action )
                                        exp = expected ).
  ENDMETHOD.

  METHOD assert_forbidden.
    cl_abap_unit_assert=>assert_false( cut->is_allowed( status = status
                                                        action = action ) ).
    TRY.
        cut->get_next_status( status = status
                              action = action ).
        cl_abap_unit_assert=>fail( 'Exception expected' ).
      CATCH zcx_ym_invalid_transition.
        RETURN.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.

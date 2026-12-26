"! Status model of a job application.
"! This class is the only place that knows which action leads to which status.
CLASS zcl_ym_appl_status DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES ty_status TYPE c LENGTH 1.
    TYPES ty_action TYPE c LENGTH 10.
    TYPES tt_actions TYPE STANDARD TABLE OF ty_action WITH EMPTY KEY.

    CONSTANTS:
      BEGIN OF status,
        draft     TYPE ty_status VALUE 'D',
        submitted TYPE ty_status VALUE 'S',
        invited   TYPE ty_status VALUE 'I',
        offered   TYPE ty_status VALUE 'O',
        rejected  TYPE ty_status VALUE 'R',
        withdrawn TYPE ty_status VALUE 'W',
      END OF status.

    CONSTANTS:
      BEGIN OF action,
        submit   TYPE ty_action VALUE 'SUBMIT',
        invite   TYPE ty_action VALUE 'INVITE',
        offer    TYPE ty_action VALUE 'OFFER',
        reject   TYPE ty_action VALUE 'REJECT',
        withdraw TYPE ty_action VALUE 'WITHDRAW',
      END OF action.

    "! Fills the table of allowed transitions.
    METHODS constructor.

    "! Final statuses cannot be left again.
    METHODS is_final
      IMPORTING
        status        TYPE ty_status
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Checks a transition without raising an exception.
    METHODS is_allowed
      IMPORTING
        status        TYPE ty_status
        action        TYPE ty_action
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Returns the new status or raises an exception if the transition is not allowed.
    METHODS get_next_status
      IMPORTING
        status        TYPE ty_status
        action        TYPE ty_action
      RETURNING
        VALUE(result) TYPE ty_status
      RAISING
        zcx_ym_invalid_transition.

    "! Used by feature control to enable or disable buttons.
    METHODS get_allowed_actions
      IMPORTING
        status        TYPE ty_status
      RETURNING
        VALUE(result) TYPE tt_actions.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_transition,
        status      TYPE ty_status,
        action      TYPE ty_action,
        next_status TYPE ty_status,
      END OF ty_transition.
    TYPES tt_transitions TYPE SORTED TABLE OF ty_transition WITH UNIQUE KEY status action.

    DATA transitions TYPE tt_transitions.
ENDCLASS.



CLASS zcl_ym_appl_status IMPLEMENTATION.

  METHOD constructor.
    transitions = VALUE #(
      ( status = status-draft     action = action-submit   next_status = status-submitted )
      ( status = status-draft     action = action-withdraw next_status = status-withdrawn )
      ( status = status-submitted action = action-invite   next_status = status-invited )
      ( status = status-submitted action = action-reject   next_status = status-rejected )
      ( status = status-submitted action = action-withdraw next_status = status-withdrawn )
      ( status = status-invited   action = action-invite   next_status = status-invited )
      ( status = status-invited   action = action-offer    next_status = status-offered )
      ( status = status-invited   action = action-reject   next_status = status-rejected )
      ( status = status-invited   action = action-withdraw next_status = status-withdrawn ) ).
  ENDMETHOD.


  METHOD is_final.
    result = xsdbool( status = zcl_ym_appl_status=>status-offered
                   OR status = zcl_ym_appl_status=>status-rejected
                   OR status = zcl_ym_appl_status=>status-withdrawn ).
  ENDMETHOD.


  METHOD is_allowed.
    result = xsdbool( line_exists( transitions[ status = status
                                                action = action ] ) ).
  ENDMETHOD.


  METHOD get_next_status.
    READ TABLE transitions INTO DATA(transition)
      WITH TABLE KEY status = status
                     action = action.
    IF sy-subrc <> 0.
      RAISE EXCEPTION NEW zcx_ym_invalid_transition( status = status
                                                     action = action ).
    ENDIF.
    result = transition-next_status.
  ENDMETHOD.


  METHOD get_allowed_actions.
    result = VALUE #( FOR transition IN transitions WHERE ( status = status )
                      ( transition-action ) ).
  ENDMETHOD.

ENDCLASS.

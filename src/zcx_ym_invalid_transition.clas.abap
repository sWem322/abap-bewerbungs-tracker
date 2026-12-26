"! Raised when an action is not allowed in the current application status.
CLASS zcx_ym_invalid_transition DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_t100_message.

    CONSTANTS:
      BEGIN OF invalid_transition,
        msgid TYPE symsgid VALUE 'ZYM_BEWERBUNG',
        msgno TYPE symsgno VALUE '001',
        attr1 TYPE scx_attrname VALUE 'ACTION',
        attr2 TYPE scx_attrname VALUE 'STATUS',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF invalid_transition.

    DATA status TYPE zcl_ym_appl_status=>ty_status READ-ONLY.
    DATA action TYPE zcl_ym_appl_status=>ty_action READ-ONLY.

    "! Keeps status and action so that callers can show them in the message.
    METHODS constructor
      IMPORTING
        status   TYPE zcl_ym_appl_status=>ty_status
        action   TYPE zcl_ym_appl_status=>ty_action
        previous TYPE REF TO cx_root OPTIONAL.
ENDCLASS.



CLASS zcx_ym_invalid_transition IMPLEMENTATION.

  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( previous = previous ).
    me->status = status.
    me->action = action.
    if_t100_message~t100key = invalid_transition.
  ENDMETHOD.

ENDCLASS.

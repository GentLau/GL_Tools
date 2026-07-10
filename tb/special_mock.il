;; ===================================================================
;; special_mock.il - shared special-test mock
;;
;; Notes:
;;   - Only keep the minimum mock needed by special tests.
;;   - Currently only mocks `GLTf_rebuildMenu`.
;; ===================================================================

TB_rebuildMenu_called = nil
TB_rebuildMenu_callCount = 0

procedure(TB_resetSpecialMocks()
  TB_rebuildMenu_called = nil
  TB_rebuildMenu_callCount = 0
)

procedure(GLTf_rebuildMenu()
  TB_rebuildMenu_called = t
  TB_rebuildMenu_callCount = TB_rebuildMenu_callCount + 1
  t
)

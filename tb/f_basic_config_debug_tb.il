;; ===================================================================
;; f_basic_config_debug_tb.il - targeted debug for hint label path
;; ===================================================================

GLT_tb_envRoot = "/share/jtliu/GLT_env"

load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))

unless(boundp('GLTi_strEqual)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_string.il"))
)
unless(boundp('GLTi_pathToAbsolute)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_path.il"))
)
unless(boundp('GLTi_assocGet)
  loadi(strcat(GLT_tb_envRoot "/src/utils/u_list_assoc.il"))
)
unless(boundp('GLTi_fileExists)
  loadi(strcat(GLT_tb_envRoot "/src/backend/b_file_io.il"))
)

loadi(strcat(GLT_tb_envRoot "/src/frontend/f_widget_wrappers.il"))
load(strcat(GLT_tb_envRoot "/tb/tb_util.il"))
loadi(strcat(GLT_tb_envRoot "/src/frontend/f_basic_config.il"))

;; Local debug overrides for this module only.
procedure(GLTf_cacheDirFieldRead()
  printf("DEBUG Read cacheDirField => %L\n" TB_cacheDirField_value)
  TB_cacheDirField_value
)

procedure(GLTf_cacheDirHintLabelFill(value)
  printf("DEBUG Fill cacheDirHintLabel <= %L\n" value)
  TB_cacheDirHintLabel_value = value
)

procedure(GLTf_logFileFieldRead()
  printf("DEBUG Read logFileField => %L\n" TB_logFileField_value)
  TB_logFileField_value
)

procedure(GLTf_logFileHintLabelFill(value)
  printf("DEBUG Fill logFileHintLabel <= %L\n" value)
  TB_logFileHintLabel_value = value
)

procedure(TB_debug_cacheDirFieldChangedCB()
  printf("\n===== DEBUG cacheDirFieldChangedCB =====\n")
  TB_reset()
  TB_cacheDirField_value = "/test/cache"
  GLTv_config = list(list('cacheDir "/saved/cache"))
  printf("DEBUG before: current=%L saved=%L\n"
    TB_cacheDirField_value
    GLTi_assocGet('cacheDir GLTv_config)
  )
  let((result)
    result = GLTf_cacheDirFieldChangedCB(nil nil "/test/cache" nil)
    printf("DEBUG errset result => %L\n" result)
  )
  printf("DEBUG final TB_cacheDirHintLabel_value => %L\n" TB_cacheDirHintLabel_value)
)

procedure(TB_debug_cacheDirHintLabelRefresh_all()
  printf("\n===== DEBUG cacheDirHintLabelRefresh(all) =====\n")

  TB_reset()
  let((result)
    result = GLTf_cacheDirHintLabelRefresh("" "/saved")
    printf("DEBUG empty errset => %L\n" result)
    printf("DEBUG empty label => %L\n" TB_cacheDirHintLabel_value)
  )

  TB_reset()
  let((result)
    result = GLTf_cacheDirHintLabelRefresh("/same" "/same")
    printf("DEBUG same errset => %L\n" result)
    printf("DEBUG same label => %L\n" TB_cacheDirHintLabel_value)
  )

  TB_reset()
  let((result)
    result = GLTf_cacheDirHintLabelRefresh("/new" "/old")
    printf("DEBUG diff errset => %L\n" result)
    printf("DEBUG diff label => %L\n" TB_cacheDirHintLabel_value)
  )

  TB_reset()
  let((result)
    result = GLTf_cacheDirHintLabelRefresh("bad" "/saved")
    printf("DEBUG bad errset => %L\n" result)
    printf("DEBUG bad label => %L\n" TB_cacheDirHintLabel_value)
  )
)

procedure(TB_debug_logFileFieldChangedCB()
  printf("\n===== DEBUG logFileFieldChangedCB =====\n")
  TB_reset()
  TB_logFileField_value = "/test/log"
  GLTv_config = list(list('logConfig list(list('logFilePath "/saved/log"))))
  printf("DEBUG before: current=%L saved=%L\n"
    TB_logFileField_value
    GLTi_assocGet('logFilePath GLTi_assocGet('logConfig GLTv_config))
  )
  let((result)
    result = GLTf_logFileFieldChangedCB(nil nil "/test/log" nil)
    printf("DEBUG errset result => %L\n" result)
  )
  printf("DEBUG final TB_logFileHintLabel_value => %L\n" TB_logFileHintLabel_value)
)

procedure(TB_debug_logFileHintLabelRefresh_all()
  printf("\n===== DEBUG logFileHintLabelRefresh(all) =====\n")

  TB_reset()
  let((result)
    result = GLTf_logFileHintLabelRefresh("" "/saved")
    printf("DEBUG empty errset => %L\n" result)
    printf("DEBUG empty label => %L\n" TB_logFileHintLabel_value)
  )

  TB_reset()
  let((result)
    result = GLTf_logFileHintLabelRefresh("/same" "/same")
    printf("DEBUG same errset => %L\n" result)
    printf("DEBUG same label => %L\n" TB_logFileHintLabel_value)
  )

  TB_reset()
  let((result)
    result = GLTf_logFileHintLabelRefresh("/new" "/old")
    printf("DEBUG diff errset => %L\n" result)
    printf("DEBUG diff label => %L\n" TB_logFileHintLabel_value)
  )

  TB_reset()
  let((result)
    result = GLTf_logFileHintLabelRefresh("bad" "/saved")
    printf("DEBUG bad errset => %L\n" result)
    printf("DEBUG bad label => %L\n" TB_logFileHintLabel_value)
  )
)

procedure(TB_run_basic_config_debug()
  printf("\n########## f_basic_config debug ##########\n")
  printf("TB_DEBUG_BUILD 2026-06-08 14:35:00\n")
  TB_debug_cacheDirFieldChangedCB()
  TB_debug_cacheDirHintLabelRefresh_all()
  TB_debug_logFileFieldChangedCB()
  TB_debug_logFileHintLabelRefresh_all()
  printf("\n")
)

TB_run_basic_config_debug()

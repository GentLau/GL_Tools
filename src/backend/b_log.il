;; ===================================================================
;; b_log.il — 日志输出模块
;;
;; 职责：日志格式化、CIW/文件双通道输出、append 写入 + rename 轮转
;; 依赖：u_string.il（GLTi_strEqual）, u_list_assoc.il（GLTi_assocGet）, u_path.il（GLTi_pathToAbsolute）
;; 特许访问：GLTv_config.logConfig（直接读取全局日志配置）
;; 读写全局：GLTv_logLineCount（当前日志文件行数计数器）
;; 对外函数：
;;   GLTi_writeLog(level, msg) — 写日志
;; ===================================================================

;; 输入：level — 'ERROR / 'WARN / 'INFO / 'DEBUG，msg — 日志内容字符串
;; 输出：(success info) — 成功 (t "")，失败 (nil "<reason>")
;; 功能：
;;   1. DEBUG 快速路径：level='DEBUG 且 debug 开关关 → 立刻返回成功
;;   2. 格式化日志行（含时间戳和级别前缀）
;;   3. 按配置输出到 CIW 和/或文件
;;   4. 追加模式写入 O(1)，maxLogLines 满时 rename 轮转（.bak）
;; 特许直接读取全局变量 GLTv_config 的 logConfig 子结构
procedure(GLTi_writeLog(level msg)
  prog((logSub logToFile logToCIW logFilePath maxLines debug
       timestamp formatted)
    ; ── 1. 读配置 ──
    logSub = GLTi_assocGet('logConfig GLTv_config)
    unless(logSub
      return(list(nil "logConfig not found"))
    )
    logToFile   = GLTi_assocGet('logToFile logSub)
    logToCIW    = GLTi_assocGet('logToCIW logSub)
    logFilePath = GLTi_assocGet('logFilePath logSub)
    logFilePath = GLTi_pathToAbsolute(logFilePath)
    maxLines    = GLTi_assocGet('maxLogLines logSub)
    unless(maxLines
      maxLines = 0
    )
    when(stringp(maxLines)
      maxLines = atoi(maxLines)
    )
    debug       = GLTi_assocGet('GLT_debug logSub)

    ; ── 2. DEBUG 快速路径 ──
    when(level == 'DEBUG && !debug
      return(list(t ""))
    )

    ; ── 3. 格式化 ──
    timestamp = getCurrentTime()
    formatted = sprintf(nil "[%s][%s] %s\n" timestamp level msg)

    ; ── 4. CIW 输出 ──
    when(logToCIW
      printf("%s" formatted)
    )

    ; ── 5. 文件输出 ──
    when(logToFile && !GLTi_strEqual(logFilePath "")
      ; 5a. 首次惰性计数
      unless(GLTv_logLineCount
        GLTv_logLineCount = 0
        let((countOk p)
          p = nil
          countOk = errset(
            unwindProtect(
              prog((line)
                p = infile(logFilePath)
                when(p
                  while(gets(line p)
                    GLTv_logLineCount = GLTv_logLineCount + 1))
                return(t)
              )
              prog(() when(p close(p)))
            )
            nil
          )
          if(countOk then
            countOk = car(countOk)
            if(countOk then nil
              else
                printf("*WARN* GLT_log: cannot count lines, starting at 0\n")
                GLTv_logLineCount = 0
            )
          else
            printf("*WARN* GLT_log: cannot count lines, starting at 0\n")
            GLTv_logLineCount = 0
          )
        )
      )
      ; 5b. 轮转（先于追加：确保轮转后outfile立即创建新文件）
      when(maxLines > 0 && GLTv_logLineCount >= maxLines
        let((bakPath rotateOk)
          bakPath = strcat(logFilePath ".bak")
          rotateOk = errset(
            prog(()
              deleteFile(bakPath)
              renameFile(logFilePath bakPath)
              GLTv_logLineCount = 0
              return(t)
            )
            nil
          )
          if(rotateOk then
            rotateOk = car(rotateOk)
            if(rotateOk then nil
              else printf("*WARN* GLT_log: rotation failed\n"))
          else
            printf("*WARN* GLT_log: rotation failed\n"))
        )
      )
      ; 5c. 追加一行（outfile "a" 自动创建文件，轮转后文件立即可用）
      let((writeOk port)
        port = nil
        writeOk = errset(
          unwindProtect(
            prog(()
              port = outfile(logFilePath "a")
              fprintf(port "%s" formatted)
              GLTv_logLineCount = GLTv_logLineCount + 1
              return(t)
            )
            prog(() when(port close(port)))
          )
          nil
        )
        if(writeOk then
          writeOk = car(writeOk)
          if(writeOk then nil
            else printf("*ERROR* GLT_log: cannot open log file\n"))
        else
          printf("*ERROR* GLT_log: file write failed\n"))
      )
    )
    return(list(t ""))
  )
)

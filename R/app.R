# ---------------------------------------------------------------------------
# Pillar C, made real: a clinician-facing GUI (Shiny prototype).
#
# The adoption "仕掛け" that R Commander / jamovi proved: allied-health staff
# who cannot code still get a full workflow from a few clicks -- and every click
# is mirrored as readable R code (the "生成されたRコード" tab), so the GUI
# doubles as an on-ramp into R. Progressive disclosure: load a case, tweak MCID
# and the clinical hypothesis, record a session, "解析実行" -> trajectory,
# SCED value boxes, honest reasoning, and the auto-drafted progress note.
# ---------------------------------------------------------------------------

#' Build the PhysioRehab clinician prototype GUI
#'
#' @return a Shiny app object (pass to [shiny::runApp] or print to launch).
#' @export
#' @examples
#' \dontrun{
#' # Requires shiny and bslib.
#' app <- rehab_app()
#' shiny::runApp(app)
#' }
rehab_app <- function() {
  for (p in c("shiny", "bslib"))
    if (!requireNamespace(p, quietly = TRUE))
      stop("package '", p, "' is required for the GUI", call. = FALSE)

  icf_choices <- c("d450 \u6b69\u884c" = "d450", "b770 \u6b69\u884c\u30d1\u30bf\u30fc\u30f3" = "b770",
                   "b730 \u7b4b\u529b" = "b730", "b735 \u75d9\u7e2e" = "b735")

  ui <- bslib::page_sidebar(
    title = "PhysioRehab \u2014 \u5358\u4e00\u4e8b\u4f8b\u30ea\u30cf\u8a55\u4fa1\uff08\u5fdc\u7528\u30ec\u30a4\u30e4\u30fc#1: \u30ea\u30cf\u30d3\u30ea\u30c6\u30fc\u30b7\u30e7\u30f3\uff09",
    sidebar = bslib::sidebar(
      width = 330,
      shiny::helpText("\u60a3\u8005\u306e\u7d4c\u6642\u8a55\u4fa1\u3092\u76ee\u6a19\u53c2\u7167\u3067\u884c\u3044\u307e\u3059\u3002"),
      shiny::sliderInput("mcid", "MCID\uff08m/s\uff09", min = 0.05, max = 0.30,
                         value = 0.16, step = 0.01),
      shiny::tags$hr(),
      shiny::strong("\u81e8\u5e8a\u4eee\u8aac"),
      shiny::checkboxInput("h_speed", "\u6b69\u884c\u901f\u5ea6\u304cMCID\u3092\u8d85\u3048\u3066\u6539\u5584", TRUE),
      shiny::checkboxGroupInput("h_icf", "\u4ee5\u4e0b\u306eICF\u304c1\u6bb5\u968e\u4ee5\u4e0a\u6539\u5584",
                                choices = icf_choices, selected = c("d450", "b735")),
      shiny::actionButton("run", "\u89e3\u6790\u5b9f\u884c", class = "btn-primary",
                          width = "100%"),
      shiny::tags$hr(),
      shiny::strong("\u65b0\u898f\u30bb\u30c3\u30b7\u30e7\u30f3\u3092\u8a18\u9332"),
      shiny::selectInput("s_phase", "\u30d5\u30a7\u30fc\u30ba",
                         c("baseline", "intervention"), "intervention"),
      shiny::numericInput("s_speed", "\u6b69\u884c\u901f\u5ea6 m/s", 0.68, 0.1, 1.5, 0.01),
      shiny::selectInput("s_d450", "ICF d450 \u6b69\u884c", 0:4, 2),
      shiny::selectInput("s_b770", "ICF b770 \u6b69\u884c\u30d1\u30bf\u30fc\u30f3", 0:4, 2),
      shiny::numericInput("s_gas", "GAS", 1, -2, 2, 1),
      shiny::actionButton("add", "\u30bb\u30c3\u30b7\u30e7\u30f3\u8ffd\u52a0", width = "100%")
    ),
    bslib::navset_card_tab(
      bslib::nav_panel(
        "\u7d50\u679c",
        bslib::layout_columns(
          fill = FALSE,
          bslib::value_box("NAP\uff08\u52b9\u679c\u91cf\uff09", shiny::textOutput("vb_nap"),
                           theme = "primary"),
          bslib::value_box("\u0394 \u6b69\u884c\u901f\u5ea6", shiny::textOutput("vb_delta"),
                           theme = "secondary"),
          bslib::value_box("MCID\u5224\u5b9a", shiny::textOutput("vb_mcid"))
        ),
        bslib::card(bslib::card_header("\u5358\u4e00\u4e8b\u4f8b\u30c8\u30e9\u30b8\u30a7\u30af\u30c8\u30ea"),
                    shiny::plotOutput("plot", height = "380px")),
        bslib::card(bslib::card_header("\u81e8\u5e8a\u63a8\u8ad6\uff08\u4eee\u8aac\u2192\u6839\u62e0\uff09"),
                    shiny::uiOutput("reason")),
        bslib::card(bslib::card_header("\u81ea\u52d5\u4e0b\u66f8\u304d\u7d4c\u904e\u8a18\u9332"),
                    shiny::uiOutput("note"))
      ),
      bslib::nav_panel(
        "\u751f\u6210\u3055\u308c\u305fR\u30b3\u30fc\u30c9",
        shiny::helpText("\u30af\u30ea\u30c3\u30af\u64cd\u4f5c\u306f\u4e0b\u306eR\u30b3\u30fc\u30c9\u3068\u7b49\u4fa1\u3067\u3059\uff08GUI\u306fR\u3078\u306e\u5165\u53e3\uff09\u3002"),
        shiny::verbatimTextOutput("code")
      ),
      bslib::nav_panel("\u30bb\u30c3\u30b7\u30e7\u30f3\u4e00\u89a7", shiny::tableOutput("sessions"))
    )
  )

  server <- function(input, output, session) {
    ep <- shiny::reactiveVal(simulate_stroke_gait_case())

    shiny::observeEvent(input$add, {
      e <- ep()
      nextdate <- max(e$sessions$date) + 3
      gid <- if (length(e$goals)) e$goals[[1]]$id else "G1"
      e <- add_session(
        e, nextdate, input$s_phase, gait_speed = input$s_speed,
        icf = list(d450 = as.integer(input$s_d450),
                   b770 = as.integer(input$s_b770)),
        gas = stats::setNames(list(as.integer(input$s_gas)), gid))
      ep(e)
    })

    hyp <- shiny::reactive({
      icf <- stats::setNames(rep(1L, length(input$h_icf)), input$h_icf)
      rehab_hypothesis("GUI\u5165\u529b\u306b\u3088\u308b\u4eee\u8aac",
                       expect_speed_mcid = isTRUE(input$h_speed),
                       expect_icf = icf)
    })

    # Fires once at startup (ignoreNULL=FALSE) and on every "解析実行" click.
    analysis <- shiny::eventReactive(input$run, {
      rehab_workflow(ep(), hyp(), mcid = input$mcid, out_dir = tempdir())
    }, ignoreNULL = FALSE)

    output$vb_nap <- shiny::renderText({
      r <- analysis(); sprintf("%.2f\uff08%s\uff09", r$sced$nap, r$sced$interpretation)
    })
    output$vb_delta <- shiny::renderText({
      sprintf("%.2f m/s", analysis()$sced$delta)
    })
    output$vb_mcid <- shiny::renderText({
      if (isTRUE(analysis()$sced$exceeds_mcid)) "MCID\u8d85\u3048" else "MCID\u672a\u6e80"
    })
    output$plot <- shiny::renderPlot({
      plot_trajectory(ep(), mcid = input$mcid, ylab = "\u5feb\u9069\u6b69\u884c\u901f\u5ea6 (m/s)")
    })
    output$reason <- shiny::renderUI({
      r <- analysis(); shiny::req(r$reasoning)
      items <- lapply(r$reasoning$items, function(it) {
        mark <- if (is.na(it$supported)) "\u2014" else if (it$supported) "\u25cb" else "\u00d7"
        col <- if (isTRUE(it$supported)) "#1a7f37"
               else if (is.na(it$supported)) "#777" else "#cf222e"
        shiny::tags$li(shiny::HTML(sprintf(
          "<b style='color:%s'>[%s]</b> %s \u2014 <span style='color:#555'>%s</span>",
          col, mark, it$claim, it$evidence)))
      })
      shiny::tagList(
        shiny::tags$p(shiny::tags$b("\u7dcf\u5408\u5224\u5b9a\uff1a"), r$reasoning$overall),
        shiny::tags$ul(items))
    })
    output$note <- shiny::renderUI(shiny::markdown(analysis()$report))
    output$code <- shiny::renderText({
      icfstr <- paste(sprintf("%s = 1", input$h_icf), collapse = ", ")
      paste0(
        "library(PhysioRehab)\n",
        "ep  <- simulate_stroke_gait_case()\n",
        "hyp <- rehab_hypothesis(\n",
        "  \"\u8ab2\u984c\u6307\u5411\u578b\u6b69\u884c\u7df4\u7fd2\u306e\u52b9\u679c\u4eee\u8aac\",\n",
        "  expect_speed_mcid = ", isTRUE(input$h_speed), ",\n",
        "  expect_icf = c(", icfstr, "))\n",
        "res <- rehab_workflow(ep, hyp, mcid = ", input$mcid, ")\n",
        "res$report      # \u7d4c\u904e\u8a18\u9332\uff08\u81ea\u52d5\u4e0b\u66f8\u304d\uff09\n",
        "res$plot_file   # \u8ecc\u8de1\u56f3\n")
    })
    output$sessions <- shiny::renderTable({
      s <- ep()$sessions
      keep <- intersect(c("session", "phase", "gait_speed", "icf_d450",
                          "icf_b770", "gas_G1"), names(s))
      s[keep]
    }, digits = 2)
  }

  shiny::shinyApp(ui, server)
}

#' Launch the PhysioRehab GUI in a browser
#' @param ... passed to [shiny::runApp].
#' @export
#' @examples
#' \dontrun{
#' launch_rehab_app()
#' }
launch_rehab_app <- function(...) {
  shiny::runApp(rehab_app(), ...)
}

library(shiny)
library(ggplot2)

shinyServer(function(input, output, session) {
  
  # ---- 1. Read the uploaded file -------------------------------------
  data <- reactive({
    req(input$file)
    inFile <- input$file[1, ]
    ext <- tolower(tools::file_ext(inFile$name))
    df <- tryCatch({
      if (ext %in% c("tsv", "txt"))
        read.delim(inFile$datapath, check.names = FALSE, stringsAsFactors = FALSE)
      else
        read.csv(inFile$datapath, check.names = FALSE, stringsAsFactors = FALSE)
    }, error = function(e) NULL)
    validate(need(!is.null(df) && nrow(df) > 0, "Could not read the file."))
    df
  })
  
  # ---- 2. Column metadata + sensible defaults -----------------------
  cols <- reactive({
    df <- data(); req(df)
    is_num <- vapply(df, function(col) {
      if (is.numeric(col)) return(TRUE)
      suppressWarnings(!all(is.na(as.numeric(as.character(col)))))
    }, logical(1))
    num_cols <- names(df)[is_num]
    all_cols <- names(df)
    guess <- grep("name|sample|id|subject|patient|label", all_cols,
                  ignore.case = TRUE, value = TRUE)
    list(
      num_cols = num_cols, all_cols = all_cols,
      def_x = if (length(num_cols) >= 1) num_cols[1] else all_cols[1],
      def_y = if (length(num_cols) >= 2) num_cols[2] else all_cols[2],
      def_l = if (length(guess) >= 1) guess[1] else all_cols[1]
    )
  })
  
  # ---- 3. Dynamic variable controls -----------------------------------
  output$var_controls <- renderUI({
    C <- cols(); req(C)
    if (identical(input$plot_type, "scatter")) {
      tagList(
        selectInput("x_axis", "x axis", choices = C$num_cols, selected = C$def_x),
        selectInput("y_axis", "y axis", choices = C$num_cols, selected = C$def_y),
        selectInput("label",  "hover label (e.g. sample name)",
                    choices = C$all_cols, selected = C$def_l),
        hr(),
        checkboxInput("fit",   "Show regression line", TRUE),
        checkboxInput("showr", "Show r / p on plot", TRUE)
      )
    } else {
      tagList(
        selectInput("bar_mode", "Stacked bar type",
                    choices = c("Counts by category" = "counts",
                                "Stack numeric columns" = "values"),
                    selected = "counts"),
        selectInput("bar_x", "x axis (grouping)",
                    choices = C$all_cols, selected = C$all_cols[1]),
        conditionalPanel(
          condition = "input.bar_mode == 'counts'",
          selectInput("bar_fill", "fill (stacked category)",
                      choices = C$all_cols, selected = C$all_cols[min(2, length(C$all_cols))])
        ),
        conditionalPanel(
          condition = "input.bar_mode == 'values'",
          selectInput("bar_stack", "columns to stack (numeric)",
                      choices = C$num_cols, selected = C$num_cols[1:min(3, length(C$num_cols))],
                      multiple = TRUE),
          selectInput("bar_agg", "aggregate by",
                      choices = c("Mean" = "mean", "Sum" = "sum"), selected = "mean")
        )
      )
    }
  })
  
  # ---- 4. Scatter prep (numeric x/y + stats) ------------------------
  prepared <- reactive({
    df <- data(); req(input$x_axis, input$y_axis)
    validate(need(input$x_axis != "" && input$y_axis != "", "Pick x and y."))
    d <- df
    d[[input$x_axis]] <- suppressWarnings(as.numeric(as.character(d[[input$x_axis]])))
    d[[input$y_axis]] <- suppressWarnings(as.numeric(as.character(d[[input$y_axis]])))
    ok <- !is.na(d[[input$x_axis]]) & !is.na(d[[input$y_axis]])
    stats <- NULL
    if (sum(ok) >= 3) {
      x <- d[[input$x_axis]][ok]; y <- d[[input$y_axis]][ok]
      ct <- suppressWarnings(cor.test(x, y, method = "pearson"))
      cf <- coef(lm(y ~ x))
      pval <- ct$p.value
      ptxt <- if (pval < 0.001) sprintf("%.2g", pval) else sprintf("%.3f", pval)
      stats <- list(n = sum(ok), r = ct$estimate, p = ptxt,
                    slope = unname(cf["x"]), intercept = unname(cf["(Intercept)"]))
    }
    list(d = d, stats = stats)
  })
  
  # ---- 5. Scatter plot ----------------------------------------------
  scatter_gg <- reactive({
    P <- prepared(); d <- P$d; st <- P$stats
    p <- ggplot(d, aes(x = .data[[input$x_axis]], y = .data[[input$y_axis]])) +
      geom_point(alpha = 0.8, size = 2.2, colour = "steelblue") +
      labs(x = input$x_axis, y = input$y_axis,
           title = paste(input$y_axis, "vs", input$x_axis)) +
      theme_minimal(base_size = 13)
    if (!is.null(st) && input$fit)
      p <- p + geom_abline(intercept = st$intercept, slope = st$slope,
                           colour = "firebrick", linewidth = 0.9)
    if (!is.null(st) && input$showr)
      p <- p + annotate("text", x = Inf, y = -Inf, hjust = 1.1, vjust = -0.5,
                        label = sprintf("n = %d\nPearson r = %.3f\np = %s",
                                        st$n, st$r, st$p), size = 4, colour = "grey20")
    p
  })
  
  output$scatterPlot <- renderPlot(scatter_gg())
  
  # ---- 6. Hover readout (scatter only) ------------------------------
  output$hover_info <- renderPrint({
    P <- prepared(); d <- P$d
    req(input$plot_hover)
    pt <- nearPoints(d, input$plot_hover,
                     xvar = input$x_axis, yvar = input$y_axis,
                     maxpoints = 1, threshold = 20)
    if (nrow(pt) == 0) { cat("(move the cursor over a dot)"); return() }
    lead <- c(input$label, input$x_axis, input$y_axis)
    lead <- unique(lead[!is.na(lead) & nzchar(lead)])
    cols_ <- c(lead, setdiff(names(d), lead))
    cols_ <- cols_[cols_ %in% names(pt)]
    out <- vapply(cols_, function(cn) {
      v <- pt[[cn]][1]
      if (is.numeric(v)) paste0(cn, ": ", formatC(v, format = "g", digits = 4))
      else paste0(cn, ": ", as.character(v))
    }, character(1))
    cat(paste(out, collapse = "\n"))
  })
  
  # ---- 7. Correlation text ------------------------------------------
  output$stats <- renderPrint({
    st <- prepared()$stats
    if (is.null(st)) { cat("Not enough numeric pairs."); return() }
    cat(sprintf("n = %d\nPearson r = %.3f (r2 = %.3f)\np-value = %s",
                st$n, st$r, st$r^2, st$p))
  })
  
  # ---- 8. Stacked bar plot ------------------------------------------
  output$barPlot <- renderPlot({
    df <- data(); req(input$bar_x)
    
    if (identical(input$bar_mode, "counts")) {
      req(input$bar_fill)
      d <- data.frame(
        x = factor(as.character(df[[input$bar_x]])),
        fill = factor(as.character(df[[input$bar_fill]]))
      )
      d <- d[!is.na(d$x), ]
      ggplot(d, aes(x = x, fill = fill)) +
        geom_bar(position = "stack") +
        labs(x = input$bar_x, y = "Count", fill = input$bar_fill,
             title = paste(input$bar_fill, "stacked by", input$bar_x)) +
        theme_minimal(base_size = 13) +
        theme(axis.text.x = element_text(angle = 45, hjust = 1))
      
    } else {  # values
      req(input$bar_stack, length(input$bar_stack) > 0)
      stack_cols <- intersect(input$bar_stack, names(df))
      validate(need(length(stack_cols) > 0, "Pick at least one numeric column to stack."))
      
      # melt selected columns to long format
      pieces <- lapply(stack_cols, function(cn) {
        data.frame(
          g = factor(as.character(df[[input$bar_x]])),
          series = cn,
          value = suppressWarnings(as.numeric(as.character(df[[cn]])))
        )
      })
      long <- do.call(rbind, pieces)
      long <- long[!is.na(long$g) & !is.na(long$value), ]
      
      # aggregate by group x series
      agg <- aggregate(value ~ g + series, data = long, FUN = input$bar_agg)
      
      ggplot(agg, aes(x = g, y = value, fill = series)) +
        geom_col(position = "stack") +
        labs(x = input$bar_x, y = paste0(input$bar_agg, " of stacked columns"),
             fill = "Column",
             title = paste0("Stacked ", input$bar_agg, " (", input$bar_x, ")")) +
        theme_minimal(base_size = 13) +
        theme(axis.text.x = element_text(angle = 45, hjust = 1))
    }
  })
  
  # ---- 9. Download PNG (whichever plot is active) -------------------
  output$downloadPlot <- downloadHandler(
    filename = function() "plot.png",
    content = function(file) {
      p <- if (identical(input$plot_type, "scatter")) scatter_gg() else output$barPlot()
      ggsave(file, plot = p, device = "png", width = 8, height = 5.5, dpi = 300)
    }
  )
})
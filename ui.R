library(shiny)

shinyUI(fluidPage(
  titlePanel("Plot Explorer"),
  
  sidebarLayout(
    sidebarPanel(
      fileInput("file", "Upload CSV or TSV file",
                accept = c(".csv", ".tsv", ".txt")),
      helpText("First row must be column names. Numbers use a point decimal (0.34)."),
      
      hr(),
      radioButtons("plot_type", "Plot type",
                   choices = c("Scatter" = "scatter", "Stacked bar" = "bar"),
                   selected = "scatter"),
      
      hr(),
      # variable controls change with the chosen plot type
      uiOutput("var_controls"),
      
      hr(),
      downloadButton("downloadPlot", "Download plot (PNG)")
    ),
    
    mainPanel(
      conditionalPanel(
        condition = "input.plot_type == 'scatter'",
        plotOutput("scatterPlot", height = "520px",
                   hover = hoverOpts(id = "plot_hover", delayType = "throttle")),
        h4("Point under cursor:"),
        verbatimTextOutput("hover_info"),
        h4("Correlation:"),
        verbatimTextOutput("stats")
      ),
      conditionalPanel(
        condition = "input.plot_type == 'bar'",
        plotOutput("barPlot", height = "520px")
      )
    )
  )
))
// Create a text parameter named FilePath holding the full path to merchant_applications_raw.csv.
// Then add one blank query per block below, name it as shown, and paste in the Advanced Editor.

// FactApplication
let
    Source = Csv.Document(File.Contents(FilePath), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source),
    Trimmed = Table.TransformColumns(Headers, List.Transform(Table.ColumnNames(Headers), (c) => {c, Text.Trim, type text})),
    Types = Table.TransformColumns(Trimmed, {{"merchant_type", each
        let k = Text.Lower(_) in
        if k = "retail" then "Retail" else if k = "restaurant" then "Restaurant"
        else if k = "e-commerce" then "E-commerce" else if k = "services" then "Services" else "Unknown", type text}}),
    Regions = Table.TransformColumns(Types, {{"region", each if _ = "" then "Unknown" else _, type text}}),
    Unique = Table.Distinct(Regions),
    Nulls = Table.ReplaceValue(Unique, "", null, Replacer.ReplaceValue, {"completed_at", "failure_reason"}),
    Typed = Table.TransformColumnTypes(Nulls, {{"submitted_at", type datetime}, {"completed_at", type datetime}}, "en-US"),
    Hours = Table.AddColumn(Typed, "processing_hours", each
        if [completed_at] = null then null else Duration.TotalHours([completed_at] - [submitted_at]), type number),
    SubmittedDate = Table.AddColumn(Hours, "submitted_date", each DateTime.Date([submitted_at]), type date)
in
    SubmittedDate

// DimRegion
let
    Source = Table.Distinct(Table.SelectColumns(FactApplication, {"region"}))
in
    Source

// DimMerchantType
let
    Source = Table.Distinct(Table.SelectColumns(FactApplication, {"merchant_type"}))
in
    Source

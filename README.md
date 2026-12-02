
# Synerise | Exploring e-Commerce Behavior

**SQL · DuckDB · Exploratory Data Analysis**

**Project status:** *In progress - initial data exploration*


## Project Overview

### What do I need to understand about the data before deciding which business question is worth investigating?

This project explores real-world e-commerce interactions using SQL and DuckDB.

Rather than starting with a predefined hypothesis, I'm starting by questioning what the data can actually tell me. Which events can be connected? Can I reconstruct parts of a user's journey? And, perhaps more importantly, where would I be making assumptions that the data cannot support?

I'm particularly interested in understanding how interactions evolve over time, rather than treating searches, page visits, cart additions, removals, and purchases as isolated actions.

The research direction will emerge from this exploration. Some questions may turn out to be impossible to answer with the available information, and identifying those boundaries is part of the analysis.

## Dataset

The project uses the **original Synerise dataset**, released in connection with the RecSys Challenge 2025.

It contains anonymized interactions from an online retailer, covering approximately six months, with six Parquet files:

| File | Description |
|---|---|
| `add_to_cart` | Products added to shopping carts |
| `remove_from_cart` | Products removed from shopping carts |
| `product_buy` | Product purchases |
| `page_visit` | Website page visits |
| `search_query` | User search events |
| `product_properties` | Product attributes |

**Sources:**
- [Synerise — Original Dataset](https://recsys.synerise.com/data-set)
- [Synerise RecSys 2025 — Official GitHub Repository](https://github.com/Synerise/recsys2025)

The original dataset is used for an independent SQL analysis, not as an entry to the recommendation-system competition.

The Parquet files are not included in this repository.

## Initial Exploration

The first step is to understand what information is available and how far it allows me to investigate user behavior.

Some of the questions guiding this stage are:

- **Connecting the data:** Which events can be reliably linked through `client_id`, `sku`, and timestamps? What relationships are missing?
- **Understanding sequences:** Can I identify recurring interactions with the same product over time?
- **Looking beyond cart removal:** If a user removes a product, do we observe them adding it again or purchasing it later? What would count as evidence of abandonment?
- **Interpreting searches and visits:** What can I learn from these events when the original search terms and page contents are unavailable?
- **Testing assumptions:** Does an apparent relationship between events represent a meaningful behavioral sequence, or am I inferring more than the data allows?

These are exploratory questions, not a finalized research agenda. Their feasibility will help determine the project's direction.

## Dataset Constraints

The dataset presents several interpretability challenges, some already identified in the official documentation:

- **Anonymized product names and searches:** Text is represented through quantized embeddings. I can identify products through their SKUs, but cannot recover their original names or search terms directly. This limits semantic interpretation.
- **Bucketed prices:** Prices are represented by quantile-based groups rather than actual monetary values. Relative price patterns may still be explored, but actual spending or revenue cannot be calculated from these values.
- **Page identification:** Page visits contain numeric URL identifiers without an explicit mapping to the products displayed on those pages. This restricts product-level interpretations of browsing activity.
- **Cart and session context:** The absence of explicit cart and session identifiers makes it difficult to reconstruct complete shopping journeys or determine whether a product removal represents definitive abandonment.

These limitations do not necessarily prevent behavioral analysis. They do, however, require a careful distinction between **what is observed, what can reasonably be inferred, and what remains unknown**.

## Tools & Approach

- **SQL** — data exploration, joins, aggregations, and temporal analysis
- **DuckDB CLI (v2.0.1)** — querying Parquet files directly through SQL
- **VS Code** — organizing SQL scripts and project documentation
- **Git & GitHub** — version control and documentation of project development

The initial setup uses DuckDB views to query the Parquet files without duplicating the underlying data.

SQL scripts and reproducibility instructions will be updated as the investigation progresses.

## How to Run

To reproduce the initial setup:

1. Download and extract the original Synerise dataset using the source linked above.
2. Open a terminal in the directory containing the six Parquet files.
3. Start DuckDB, creating a database if one does not already exist:

   ```bash
   duckdb synerise.duckdb
   ```

4. From the DuckDB CLI, execute `setup.sql` using the `.read` command, replacing the example path with the actual location of the project:

   ```text
   .read /path/to/synerise-analysis/setup.sql
   ```

5. Verify that the six views were created:

   ```text
   .tables
   ```

The `.tables` command is specific to the DuckDB CLI and is used here to inspect the available tables and views. It is not part of standard SQL.

**Note:** Run `setup.sql` when initializing a new database. The views persist in the database, so they do not need to be recreated each time DuckDB is opened.

The Parquet files must remain accessible at the paths referenced by the views.

---

*This is an evolving exploratory project. The final research direction, methodology, and findings will be documented as the analysis develops.*




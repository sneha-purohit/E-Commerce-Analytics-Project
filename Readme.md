# 📊 E-Commerce Analytics Project

## Overview

This project implements an **E-Commerce Analytics ETL Pipeline** using Python and MySQL, with interactive dashboards powered by Power BI. The solution is designed to ingest, clean, and transfer raw e-commerce sales data, storing it in a relational database for advanced analytics and business intelligence visualization.

---

## Features

- **ETL Pipeline in Python (Jupyter Notebook)**: Loads, cleans, and inserts large CSV datasets into MySQL.
- **Data Cleansing**: Removes invalid rows, handles missing values, enforces data types, and normalizes columns.
- **MySQL Integration**: Batch inserts and stored procedures for efficient data transfer and transformation.
- **Power BI Dashboards**: Visualizes sales, customer, and product analytics for actionable business insights.
- **Scalable Design**: Handles datasets with hundreds of thousands of rows efficiently.
- **Clear Output & Logging**: Meaningful console output at each stage of the pipeline.

---

## Tech Stack

- **Python (Jupyter Notebook)**: Data ingestion, cleaning, and ETL automation (`pandas`, `mysql-connector-python`).
- **MySQL**: Relational data storage, stored procedures for data transformation.
- **Power BI**: Interactive, shareable analytics dashboards.

---

## Project Structure

```
E-Commerce-Analytics-Project/
│
├── E-Commerce Analytics.ipynb       # Jupyter notebook for entire ETL process (Python + MySQL)
├── ECommerce_Analytics.sql          # SQL file for table creation and stored procedures
├── Dashboard Images/                # Power BI dashboard screenshots
├── data.csv                         # Example dataset (not included in repo)
├── README.md
└── ...
```

---

## How to Use

### 1. MySQL Database

- Create a MySQL database (e.g., `ECommerceAnalytics`).
- Use the provided `ECommerce_Analytics.sql` file to create the required table(s) and stored procedure(s), such as `RawSalesData` and `sp_CleanAndTransferData`.
- Update your MySQL credentials in the notebook code.

### 2. ETL Pipeline (Python in Jupyter Notebook)

- Open `E-Commerce Analytics.ipynb` in Jupyter Notebook.
- Make sure the required Python libraries (`pandas`, `mysql-connector-python`, etc.) are installed in your environment.
- Edit the credentials and file paths as needed in the notebook.
- Run the notebook step by step:
    - Load and clean data from `data.csv`
    - Insert cleaned data into MySQL
    - Call the stored procedure for further processing

**Note:** All steps (reading data, cleaning, loading to MySQL) are fully coded in Python inside the notebook; you do not need to run any shell/bash commands.

### 3. Power BI

- Connect Power BI to your MySQL database (`ECommerceAnalytics`).
- Use the cleaned/processed tables to create custom dashboards.
- Refer to the `/Dashboard Images` folder for sample report screenshots.

---

## Dashboard Samples

See the [`Dashboard Images`](./Dashboard%20Images/) directory for examples:

- **Sales Overview**
- **Customer Segmentation**
- **Product Performance**
- **Geographic Analysis**

---

## Contact

Contributions and suggestions are welcome!  
Questions ? Connect with [Sneha Purohit](https://github.com/sneha-purohit).
Feel free to [open an issue](https://github.com/sneha-purohit/Sales-Analysis-Project/issues) or submit a pull request.

---

## License

This project is licensed under the [MIT License](LICENSE).






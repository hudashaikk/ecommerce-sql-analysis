# Insights & Recommendations

Olist marketplace, Sept 2016 - Oct 2018. All money is in Brazilian reais (R$), for **delivered** orders only, with freight excluded.

> Lines marked **TODO** need results from queries I haven't seen yet (Q4/Q5 peak month, Q8, Q9, Q13, Q16). Fill them in from your own Workbench results, or delete the line.

## 1. Business overview (Q1-Q3)
- **96,478** delivered orders from **93,358** unique customers and **2,970** active sellers generated **R$13.22M** in revenue, with an average order value of **R$137.04**.
- **97.02%** of all orders (99,441) were delivered. Only **1.24%** were cancelled (625) or unavailable (609), so order fulfilment is healthy overall.
- The marketplace ramped up fast in 2017: monthly orders grew from **750 (Jan 2017)** to **3,872 (Jul 2017)**, about 5x in six months, while average order value drifted down from **R$149.06 to R$124.38**.
- Data for late 2016 is almost empty (1 order in Sep, 265 in Oct, 1 in Dec), so growth analysis should start in 2017.
- **TODO (Q4, Q5):** peak month and overall growth trend.

## 2. Products (Q6-Q9)
- Revenue is spread across many categories but still concentrated at the top: **health_beauty** (R$1.23M, 9.33%), **watches_gifts**, **bed_bath_table** and **sports_leisure** together generate **33.11%** of revenue.
- The **top 16 categories account for 78.03%** of revenue, so a relatively small set of categories drives the business (Pareto pattern).
- **TODO (Q8, Q9):** the high-revenue category with the lowest review score, and the category with the heaviest freight burden.

## 3. Customers (Q10-Q15)
- **Retention is the weak spot.** Only **3.00%** of customers (2,801 of 93,358) ordered more than once, with an average of **1.033 orders per customer**. Almost all revenue comes from first-time buyers.
- **Repeat buyers who do return tend to return quickly:** among the 2,801 repeat customers, **50.55% placed their second order within 30 days** and **68.12% within 90 days** (average gap: 81.2 days). This may include same-day or split orders, so check the same-day share before relying on it.
- **Revenue is concentrated in top spenders.** The top 10% of customers generate **41.10%** of revenue (average spend R$582 vs R$18.65 in the bottom decile, about 31x). The top 20% generate **56.62%**, while the bottom 50% generate only **16.69%**.
- **RFM segments (Q15):** "Big new spenders" (14,410 customers) and "At risk (high value)" (13,891 customers) together hold **58.14% of revenue from 30.32% of customers**. The at-risk group last ordered about **444 days** ago and spent R$275.53 on average.
- "Champions" (931) and "Loyal" (1,870) are tiny, at 1.00% and 2.00% of customers, which fits the very low repeat rate. Because about 97% of customers bought once, the RFM segments are driven mostly by recency and spend rather than frequency.
- **Geography (Q10):** São Paulo (SP) delivers **38.33%** of revenue, with RJ at **13.31%** and MG at **11.74%**, so three states make up **63.38%**. SP has about 42% of orders but a lower average order value (about **R$125**, from revenue / orders) than RJ (about R$142) and BA (about R$152).
- **TODO (Q13):** month-1 retention by cohort.

## 4. Payments (Q16)
- **TODO:** most used payment type, its share of value, and average instalments on credit cards.

## 5. Delivery and sellers (Q17-Q19)
- **Late delivery wrecks reviews (Q18).** On-time orders average **4.29** stars with **9.19%** bad reviews (1-2 stars). Orders 1-3 days late drop to **3.60** (24.04% bad), 4-7 days late to **2.11** (67.56% bad), and 8+ days late to **1.70** (79.18% bad).
- The damage comes from a small group: orders **4+ days late are only about 4.7% of orders** (4,529 of 95,824) but have a 68-79% bad-review rate.
- **Slowest states (Q17):** RR (29.3 days), AP (27.2), AM (26.4), AL (24.5) and PA (23.7). Slow does not always mean late: AP and AM have late rates of only about 4%, so their estimated dates already account for distance.
- **Worst late rates among the states I could see:** AL (**23.93%** late, 397 orders) and MA (**19.67%**, 717 orders). Larger states such as BA (14.04% late on 3,256 orders) and CE (15.32% on 1,279) also deserve attention because of their volume.
- **Sellers (Q19):** revenue is concentrated in a few large sellers. In BA, the top seller has **348 orders and R$217.9k revenue** (average review 4.13), while the next two sellers in the list have 57 and 21 orders. Some leading sellers have weaker reviews, for example the top DF seller at **3.75**.

## 6. Timing (Q20)
- Customers shop mostly in the **afternoon (12-17) and evening (18-23)**, with roughly 4,000-6,000+ orders per slot, versus only **555-725 orders at night (00-05)**.
- Looking at Sunday to Wednesday: **Monday afternoon is the busiest slot (6,068 orders)**. Monday to Wednesday are similar (about 15,100-15,700 orders each), while **Sunday is the quietest day** (11,635), especially Sunday morning (1,893).
- **TODO:** Thursday to Saturday patterns, to confirm the overall busiest day.

## Recommendations
1. **Fix late deliveries first, because they cost the most reviews.** Orders 4+ days late are under 5% of orders but score about 2 stars. Add an early-warning alert when an order is at risk of passing its estimated date, and review carrier and seller performance in the worst states (AL and MA).
2. **Fix retention.** With a 3% repeat rate, small improvements matter a lot. Run a win-back campaign for the **13,891 "At risk (high value)" customers**. As an illustration only (an assumption, not a forecast): if 5% of them reordered at their average spend, that would be roughly R$190k.
3. **Nudge a second purchase early.** Half of repeat customers come back within 30 days, so a reorder offer within the first month after delivery is the best-timed moment (after confirming the same-day share).
4. **Convert recent high spenders into repeat buyers.** The 14,410 "Big new spenders" last ordered about 140 days ago, so a well-timed offer could reach them before they drift into the at-risk group.
5. **Protect the top 10% of customers**, who generate 41% of revenue, with priority service or early access to offers.
6. **Focus inventory and seller recruitment on the top 16 categories** (78% of revenue), and grow beyond SP, RJ and MG (63% of revenue) once delivery performance in the target states is improved.
7. **Schedule promotions for Monday-Wednesday afternoons and evenings**, when order volume is highest, and look into the falling average order value in 2017 (for example bundles or free-shipping thresholds).

## Limitations
- The dataset covers only 2016-2018 and a single marketplace, and late 2016 is nearly empty.
- Revenue excludes freight and counts delivered orders only.
- Customer identity relies on `customer_unique_id`, so customers who used different details may be counted twice.
- The link between late delivery and low reviews is an association, not proof of cause, although the size of the gap makes it very likely that lateness is a major driver.

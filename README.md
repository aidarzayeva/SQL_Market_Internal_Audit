# Market – Daxili Audit Araşdırması | SQL

## Layihə haqqında

Bu layihə üç anbara malik onlayn ticarət şirkəti olan **Market**-də yaranmış inventar uyğunsuzluqlarının və mümkün saxtakarlıq hallarının SQL vasitəsilə araşdırılmasını əhatə edir.

Araşdırmanın əsas məqsədi şirkətin uçot sistemindəki mal ehtiyatları ilə fiziki inventarizasiya nəticələri arasındakı fərqləri müəyyən etmək, şübhəli əməliyyatları təhlil etmək və mümkün maliyyə itkilərini hesablamaqdır.

Layihə bir-biri ilə əlaqəli **17 tapşırıqdan** ibarətdir. Hər tapşırığın nəticəsi növbəti mərhələdə istifadə edilərək araşdırmanın əhatə dairəsi mərhələli şəkildə daraldılır.

## Verilənlər bazasının strukturu

Layihədə ümumilikdə 11 cədvəldən istifadə olunur:

- **Warehouse** – Anbar məlumatları
- **Employee** – Əməkdaş məlumatları
- **Work_Shift** – İş növbələri
- **Customer** – Müştəri məlumatları
- **Product** – Məhsul məlumatları
- **Orders** – Sifarişlər
- **Order_Item** – Sifarişlərin məhsul detalları
- **Delivery** – Çatdırılma məlumatları
- **Return_Request** – Geri qaytarılma müraciətləri
- **Inventory_Movement** – Anbar üzrə mal hərəkətləri
- **Stock_Count** – İnventarizasiya nəticələri

## Araşdırmanın mərhələləri

Layihə beş əsas mərhələdən ibarətdir:

1. **Problemin müəyyən edilməsi** – Anbarlar üzrə satış və sifariş göstəricilərinin, inventarizasiya fərqlərinin təhlili.
2. **Əməkdaşların araşdırılması** – Şübhəli anbar əməliyyatlarının, mal düzəlişlərinin və iş növbələrinin yoxlanılması.
3. **Geri qaytarılmaların təhlili** – Geri qaytarılma müraciətlərinin, çatdırılma göstəricilərinin və təsdiqlənmiş müraciətlərin araşdırılması.
4. **Mümkün saxtakarlıq əlaqələrinin müəyyən edilməsi** – Şübhəli müştəri və kuryer əlaqələrinin, təkrarlanan davranışların təhlili.
5. **Maliyyə itkilərinin hesablanması** – Anbar düzəlişləri və təsdiqlənmiş saxta geri qaytarılmalar üzrə ümumi zərərin müəyyən edilməsi.

## İstifadə olunan texnologiyalar və SQL metodları

**Texnologiyalar:**
- Oracle SQL
- Oracle SQL Developer

**İstifadə olunan SQL metodları:**
- SELECT, WHERE, GROUP BY, HAVING
- Aqreqat funksiyalar (SUM, COUNT, AVG və s.)
- JOIN əməliyyatları
- Alt sorğular (Subqueries)
- EXISTS və NOT EXISTS
- UNION ALL
- Analitik funksiyalar (LAG, SUM OVER)
- Tarix funksiyaları
- Məlumatların qruplaşdırılması və maliyyə itkilərinin hesablanması

## Layihə faylları

- **Aida Rzayeva Market project.sql** – 17 tapşırığın SQL sorğuları və araşdırmanın yekun hesabatı.
- **SQL/Drop Exist Tables.sql** – Mövcud cədvəllərin silinməsi üçün SQL skripti.
- **SQL/Generate Tables.sql** – Layihə üçün tələb olunan cədvəllərin yaradılması və məlumatların formalaşdırılması üçün SQL skripti.

## Yekun nəticə

Layihənin yekun mərhələsində araşdırma nəticələri ümumiləşdirilir və aşağıdakı məsələlərə cavab verilir:

- Anbar itkisinə görə məsuliyyət daşıyan şəxsin müəyyən edilməsi və sübutların təqdim olunması.
- Geri qaytarılma sxemində iştirak edən şəxslərin və mümkün əlaqələrin müəyyən edilməsi.
- Şübhəli sxemin işləmə mexanizminin təhlili.
- Şirkətin ümumi maliyyə itkisinin hesablanması.

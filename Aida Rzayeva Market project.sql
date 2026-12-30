-- =====================================================================
--  "MARKET" DAXİLİ AUDİT İSTİNTAQI
-- =====================================================================
--  HEKAYƏ:
--
--  "Market" 3 anbarı olan onlayn ticarət şirkətidir. Keçən həftə
--  illik maliyyə yoxlaması bitdi və auditor hesabatda bir cümlə yazdı:
--
--      "Şirkətin uçot sistemindəki mal ehtiyatı ilə fiziki inventarizasiya
--       arasında izah edilməmiş fərq var. Fərq təsadüfi deyil."
--
--  İdarə heyəti şübhələnir, amma heç kimin əlində sübut yoxdur. Şirkətdə
--  kameralar var, lakin yazılar 14 gün saxlanılır - hadisələr isə aylar
--  əvvəl başlayıb. Yeganə uzunmüddətli yaddaş BAZADIR.
--
--  Sən daxili audit şöbəsinin data analitikisən. Baş direktor səni
--  otağına çağırıb deyir:
--
--      "Mən sənə heç bir ad vermirəm, heç kimi göstərmirəm. Çünki səhv
--       adamı ittiham etsək məhkəməyə düşərik. Sən mənə RƏQƏMLƏ gəl.
--       Kim, necə, nə vaxt və neçə manat - hamısı cədvəllər ilə sübut olunsun."
--

--  BÖLMƏ I - "HARADA?"  (suallar 1-4)
--  Direktor: "Əvvəlcə mənə de görüm problem ümumiyyətlə hansı anbardadır."

-- 1. Əvvəlcə normal mənzərəni gör: son 12 ayda hər anbar üzrə ləğv
--    edilməmiş sifariş sayı və ümumi dövriyyə.
-- Filtr: order_status <> 'CANCELLED' və order_date son 12 ay
-- Nəticə: warehouse_id, warehouse_name, order_count, total_revenue
-- >>> Bu sual sadədir, amma nəticəni yadda saxla: hansı anbar ən böyükdür?
--     Sonrakı suallarda "çox itki" ilə "böyük anbar"ı qarışdırmamaq üçün lazımdır.

select * from warehouse;
select * from orders;

select
    w.warehouse_id,
    w.warehouse_name,
    count(o.order_id) as order_count,
    sum(o.total_amount) as total_revenue
from warehouse w left join orders o
on w.warehouse_id = o.warehouse_id
and o.order_status <> 'CANCELLED'
and o.order_date >= add_months(trunc(sysdate), -12)
group by w.warehouse_id, w.warehouse_name
order by total_revenue desc;


-- 2. İndi inventarizasiya nəticələrinə bax. Hər anbar üzrə neçə sayım
--    qeydi var, ümumi miqdar fərqi və həmin fərqin pul dəyəri nə qədərdir?
-- Fərq = counted_qty - system_qty (mənfi rəqəm = mal əskikdir)
-- Sıralama: pul fərqi artan (ən böyük itki yuxarıda).
-- Nəticə: warehouse_id, warehouse_name, count_records, total_diff_qty, total_diff_value
-- >>> Bu sualın cavabındakı ANBAR bundan sonrakı bütün suallarda istifadə olunacaq.
--     Onun nömrəsini bir kənara yaz.

select * from stock_count;
select * from warehouse;
select * from product;

select
    w.warehouse_id,
    w.warehouse_name,
    count(sc.count_id) as count_records,
    sum(sc.counted_qty - sc.system_qty) as total_diff_qty,
    sum((sc.counted_qty - sc.system_qty) * p.unit_price) as total_diff_value
from stock_count sc join warehouse w
on sc.warehouse_id = w.warehouse_id join product p
on sc.product_id = p.product_id
group by w.warehouse_id, w.warehouse_name
order by total_diff_value asc;


-- 3. Problemli anbarda itki nə vaxt başlayıb? Aylar üzrə itki miqdarını
--    və itki dəyərini göstər.
-- Ay ölçüsü: count_date · Filtr: yalnız 2-ci sualda tapdığın anbar
-- Sıralama: ay artan.
-- Nəticə: month_text, diff_qty, diff_value
-- ƏLAVƏ (istəyə bağlı, bal artırır): sona bir sütun da əlavə et
--    running_loss = ayların kumulyativ (yığılan) itki dəyəri.

select * from stock_count;
select * from product;

with warehouse_loss as (
    select
        sc.warehouse_id,
        sum((sc.counted_qty - sc.system_qty) * p.unit_price) as total_diff_value
    from stock_count sc join product p
    on sc.product_id = p.product_id
    group by sc.warehouse_id
),
problem_warehouse as (
    select warehouse_id
    from warehouse_loss
    order by total_diff_value asc
    fetch first 1 row only
),
monthly_loss as (
    select
        to_char(sc.count_date, 'YYYY-Month') as month_text,
        sum(sc.system_qty - sc.counted_qty) as diff_qty,
        sum((sc.system_qty - sc.counted_qty) * p.unit_price) as diff_value
    from stock_count sc join product p
    on sc.product_id = p.product_id
    where sc.warehouse_id = (
                            select warehouse_id
                            from problem_warehouse
                            )
    group by to_char(sc.count_date, 'YYYY-Month')
)
select
    month_text,
    diff_qty,
    diff_value,
    sum(diff_value) over (order by month_text) as running_loss
from monthly_loss
order by month_text asc;


-- 4. Problemli anbarda hansı məhsullar itir? Məhsul üzrə əskik miqdarı və
--    dəyərini göstər. Məhsulun qiymətini və ÇƏKİSİNİ də sütunlara sal.
-- Filtr: yalnız əskik çıxanlar (missing_qty > 0) - bunu having ilə filterlə.
-- Sıralama: itki dəyəri azalan.
-- Nəticə: product_id, product_name, unit_price, weight_kg, missing_qty, missing_value
-- >>> Sıranın yuxarısındakı 5 məhsulun ortaq cəhəti nədir? Bir cümlə ilə
--     şərh bölməsinə yaz. (Qiymətə və çəkiyə birlikdə bax.)

select * from stock_count;
select * from product;

with warehouse_loss as (
    select
        sc.warehouse_id,
        sum((sc.counted_qty - sc.system_qty) * p.unit_price) as total_diff_value
    from stock_count sc join product p
    on sc.product_id = p.product_id
    group by sc.warehouse_id
),
problem_warehouse as (
    select warehouse_id
    from warehouse_loss
    order by total_diff_value asc
    fetch first 1 row only
)
select
    p.product_id,
    p.product_name,
    p.unit_price,
    p.weight_kg,
    sum(sc.system_qty - sc.counted_qty) as missing_qty,
    sum((sc.system_qty - sc.counted_qty) * p.unit_price) as missing_value
from stock_count sc join product p
on sc.product_id = p.product_id
where sc.warehouse_id = (
                        select warehouse_id
                        from problem_warehouse
                        )
group by p.product_id, p.product_name, p.unit_price, p.weight_kg
having sum(sc.system_qty - sc.counted_qty) > 0
order by missing_value desc;

--İlk 5 məhsulun əsas ortaq xüsusiyyəti onların nisbətən yüksək qiymətli olmasıdır. 
--Xüsusilə elektronika və aksesuar məhsulları üstünlük təşkil edir. 
--Bu isə onların oğurluq riski baxımından diqqətlə araşdırılmalı olduğunu göstərir.
-- Bu 5 məhsulun itkisi = 12430 azn, ümumi 11 məhsulun isə 13410 azn. Bu da ümümi itkinin 92.69 %-ni təşkil edir

select 3720 + 2280 + 2250 + 2150 + 2030 from dual;
select 12430/13410*100 from dual;


--  BÖLMƏ II - "ANBARIN İÇİNDƏ KİM?"  (suallar 5-8)
--  Direktor: "Mal öz-özünə yox olmur. Sistemə kim toxunub?"

-- 5. Sistemdə malı "silmək" üçün ADJUSTMENT hərəkəti istifadə olunur.
--    Bütün anbarlar üzrə hansı işçi neçə ADJUSTMENT edib, ümumi miqdar
--    və ümumi pul dəyəri nə qədərdir?
-- Filtr: movement_type = 'ADJUSTMENT'
-- Sıralama: pul dəyəri artan (ən böyük mənfi yuxarıda).
-- Nəticə: employee_id, full_name, warehouse_name, adjustment_count,
--         total_adjusted_qty, total_adjusted_value
-- >>> Burada bir işçi qalan hamıdan kəskin fərqlənir. Onun employee_id-si
--     bundan sonra "ŞÜBHƏLİ №1"dir. Nömrəsini yaz.

select * from inventory_movement;
select * from employee;
select * from product;
select * from warehouse;

select
    e.employee_id,
    e.first_name || ' ' || e.last_name as full_name,
    w.warehouse_name,
    count(m.movement_id) as adjustment_count,
    sum(m.quantity) as total_adjusted_qty,
    sum(m.quantity * p.unit_price) as total_adjusted_value
from inventory_movement m join employee e
on m.employee_id = e.employee_id join warehouse w
on m.warehouse_id = w.warehouse_id join product p
on m.product_id = p.product_id
where m.movement_type = 'ADJUSTMENT'
group by 
    e.employee_id, 
    e.first_name, 
    e.last_name,
    w.warehouse_name
order by total_adjusted_value asc;

-- Şübhəli - employee_id 204 Rövşən Nəbiyev


-- 6. Hər ADJUSTMENT hərəkətinin edildiyi gün həmin işçinin növbəsi nə idi?
--    İşçi və növbə tipi üzrə hərəkət sayını göstər.
-- Birləşdirmə: work_shift ilə HƏM employee_id, HƏM DƏ tarix üzrə birləşdirin
--              (on s.employee_id = m.employee_id and s.shift_date = m.movement_date)
-- Qeyd: həmin gün işçinin ümumiyyətlə növbəsi yoxdursa 'NOVBESIZ' yazılsın
--       (left join + nvl).
-- Nəticə: employee_id, full_name, shift_type, adjustment_count
-- >>> ŞÜBHƏLİ №1-in düzəlişləri əsasən hansı növbədə edilib?

select * from inventory_movement;
select * from employee;
select * from work_shift;

select
    e.employee_id,
    e.first_name || ' ' || e.last_name as full_name,
    nvl(s.shift_type, 'NOVBESIZ') as shift_type,
    count(m.movement_id) as adjustment_count
from inventory_movement m join employee e
on m.employee_id = e.employee_id left join work_shift s
on s.employee_id = m.employee_id
and s.shift_date = m.movement_date
where m.movement_type = 'ADJUSTMENT'
group by
    e.employee_id,
    e.first_name,
    e.last_name,
    nvl(s.shift_type, 'NOVBESIZ')
order by
    adjustment_count desc;

-- ŞÜBHƏLİ №1-in düzəlişləri əsasən gecə növbədə edilib.


-- 7. İndi 6-cı sualdakı 'NOVBESIZ' sətirlərin arxasında nə olduğuna bax:
--    hansı ADJUSTMENT hərəkətləri işçinin ÜMUMİYYƏTLƏ növbədə OLMADIĞI
--    gün edilib? Yəni adam işdə deyildi, amma sistemə giriş olub.
-- Həll: not exists
-- Sıralama: tarix artan.
-- Nəticə: movement_id, employee_id, full_name, movement_date, product_name, quantity
-- >>> Bu, hesabatın ən güclü sübutudur. Neçə sətirdir və kimə aiddir?

select * from inventory_movement;
select * from employee;
select * from product;
select * from work_shift;

select
    m.movement_id,
    e.employee_id,
    e.first_name || ' ' || e.last_name as full_name,
    m.movement_date,
    p.product_name,
    m.quantity
from inventory_movement m join employee e
on m.employee_id = e.employee_id join product p
on m.product_id = p.product_id
where m.movement_type = 'ADJUSTMENT'
and not exists (
                select s.employee_id
                from work_shift s
                where s.employee_id = m.employee_id
                and s.shift_date = m.movement_date
                )
order by m.movement_date asc;


-- 6 nömrəli tapşırıqda da gördüyümüz kimi Rövşən Nəbiyev ÜMUMİYYƏTLƏ növbədə OLMADIĞI gün 3 dəfə
-- ADJUSTMENT edib. Bu tapşırıqda isə həmin malların adını və sayını görürük.


-- 8. ŞÜBHƏLİ №1-in bütün ADJUSTMENT hərəkətlərini xronoloji sırala və hər
--    hərəkət üçün ƏVVƏLKİ hərəkətdən neçə gün keçdiyini hesabla.
-- Filtr: movement_type = 'ADJUSTMENT' və employee_id = ŞÜBHƏLİ №1
-- İpucu: lag(movement_date) over (order by movement_date)
--        Oracle-da iki tarixi çıxsan nəticə gün sayı olur.
-- Nəticə: movement_id, movement_date, product_name, quantity, prev_date, days_since_prev
-- >>> Aralıqlara bax: təsadüfi görünür, yoxsa qrafik üzrə?

select * from inventory_movement;
select * from product;

select
    movement_id,
    movement_date,
    product_name,
    quantity,
    prev_date,
    movement_date - prev_date as days_since_prev
from (
        select
            m.movement_id,
            m.movement_date,
            p.product_name,
            m.quantity,
            lag(m.movement_date) over (order by m.movement_date asc) as prev_date
        from inventory_movement m join product p
        on p.product_id = m.product_id
        where m.movement_type = 'ADJUSTMENT'
        and m.employee_id = 204
    )
order by movement_date asc;

-- Əməliyyatlar arasında əsasən 7–10 günlük intervallar müşahidə olunur 
-- və 8–10 günlük müddətlər dəfələrlə təkrarlanır. 


--  BÖLMƏ III - "ANBARDAN KƏNARDA NƏ BAŞ VERİR?"  (suallar 9-12)
--  Direktor: "Anbar itkisi hesabatdakı fərqin hamısını izah etmir.
--             Başqa bir boşluq da var."

-- 9. Geri qaytarma səbəbləri üzrə ümumi mənzərə: hər səbəb kodu üzrə
--    müraciət sayı və ümumi geri ödəniş məbləği.
-- Sıralama: müraciət sayı azalan.
-- Nəticə: reason_code, request_count, total_refund
-- >>> Sağlam onlayn mağazada "mal çatmadı" iddiası bütün qaytarmaların
--     5-10%-i olur. Burada nə qədərdir? Öz-özünə hesabla və şərh yaz.
-- ƏLAVƏ (istəyə bağlı): sonuncu sütun kimi pct_of_all əlavə et —
--    hər səbəbin ümumi say içindəki faizi.

select * from return_request;

select
    reason_code,
    count(return_id) as request_count,
    sum(refund_amount) as total_refund
from return_request
group by reason_code
order by request_count desc;
    
-- "mal çatmadı" iddiası (not received) bütün qaytarmaların 45.88%-ni təşkil edir.

select 39/(39+18+15+13)*100 from dual;


-- 10. Kuryerlər üzrə: neçə sifariş çatdırıb, həmin sifarişlərdən neçəsi
--     üçün 'NOT_RECEIVED' iddiası verilib və bu neçə faizdir?
-- Birləşdirmə: return_request-i left join ilə qoşun (iddiası olmayan
--              çatdırılmalar da sayılmalıdır).
-- DİQQƏT: bir sifarişə birdən çox qaytarma düşə bilər - çatdırılma sayını
--         count(distinct d.order_id) ilə hesablayın, yoxsa faiz şişəcək.
-- Filtr: ən azı 10 çatdırılma etmiş kuryerlər (having).
-- Sıralama: faiz azalan.
-- Nəticə: courier_id, full_name, delivered_count, not_received_count, not_received_pct
-- >>> Burada da bir nəfər qalan hamıdan kəskin fərqlənir.
--     Onun employee_id-si "ŞÜBHƏLİ №2"dir. Nömrəsini yaz.

select * from delivery;
select * from employee;
select * from return_request;

select
    e.employee_id as courier_id,
    e.first_name || ' ' || e.last_name as full_name,
    count(distinct d.order_id) as delivered_count,
    count(distinct case 
                    when r.reason_code = 'NOT_RECEIVED' then d.order_id
                    end) as not_received_count,
    round(
        count(distinct case
                        when r.reason_code = 'NOT_RECEIVED' then d.order_id
                        end) / count(distinct d.order_id) * 100,
        2) as not_received_pct
from delivery d join employee e
on e.employee_id = d.courier_id left join return_request r
on r.order_id = d.order_id
group by
    e.employee_id,
    e.first_name,
    e.last_name
having count(distinct d.order_id) >= 10
order by not_received_pct desc;

-- Ceyhun Səmədovun (courier_id 206) göstəricisi digər kuryerlərdən kəskin fərqlənir. 
-- Onun çatdırdığı 91 sifarişin 34-ü üzrə malın müştəriyə çatmadığı iddia edilib. Bu 37,36% təşkil edir.


-- 11. Məntiq yoxlaması: geri qaytarma TƏSDİQLƏNİBSƏ (APPROVED), mal fiziki
--     olaraq anbara qayıtmalıdır - yəni həmin sifariş üçün 'RETURN_IN'
--     hərəkəti olmalıdır (inventory_movement.reference_order_id sütunu).
--     Təsdiqlənib, amma anbara HEÇ NƏ qayıtmayan halları tap və səbəb kodu
--     üzrə qrupla.
-- Həll: not exists
-- Nəticə: reason_code, request_count, total_loss
-- >>> Hansı səbəb kodunda mal demək olar heç vaxt geri gəlmir? Niyə?

select * from return_request;
select * from inventory_movement;

select
    r.reason_code,
    count(r.return_id) as request_count,
    sum(r.refund_amount) as total_loss
from return_request r
where r.return_status = 'APPROVED'
and not exists (
                select m.movement_id
                from inventory_movement m
                where m.reference_order_id = r.order_id
                and m.movement_type = 'RETURN_IN'
)
group by r.reason_code
order by total_loss desc;

-- Təsdiqlənmiş qaytarmaların 89,74%-i NOT_RECEIVED səbəbi ilə qeydə alınıb. 
-- Bu iddialar üzrə təsdiqlənmiş qaytarılma məbləği 27855 azn təşkil edir və ümumi məbləğin 90,83%-nə bərabərdir.

select round(35 / (35+3+1) * 100, 2) from dual;
select round(27855 / (27855+2557+255) * 100, 2) from dual;


-- 12. Bu təsdiqləri kim verib? Hər işçi üzrə təsdiqlədiyi müraciət sayı,
--     müraciətdən təsdiqə qədər ORTA gün sayı və bunların içində neçəsinin
--     'NOT_RECEIVED' olduğu.
-- Filtr: return_status = 'APPROVED'
-- Orta gün: avg(approve_date - request_date)
-- Sıralama: orta gün sayı artan.
-- Nəticə: employee_id, full_name, approved_count, avg_approve_days, not_received_count
-- >>> Normal təsdiq müddəti neçə gündür? Kim fərqlənir?

select * from return_request;
select * from employee;

select
    e.employee_id,
    e.first_name || ' ' || e.last_name as full_name,
    count(r.return_id) as approved_count,
    round(avg(r.approve_date - r.request_date), 2) as avg_approve_days,
    count(case
            when r.reason_code = 'NOT_RECEIVED'
            then r.return_id
            end) as not_received_count
from return_request r join employee e
on r.approved_by = e.employee_id
where r.return_status = 'APPROVED'
group by
    e.employee_id,
    e.first_name,
    e.last_name
order by avg_approve_days asc;

-- Digər əməkdaşlarda təsdiqləmə müddəti təxminən 3 gün olduğu halda, 
-- Aygün Şükürovanın müraciətləri orta hesabla 1 gündən az müddətdə təsdiqlənib.


--  BÖLMƏ IV - "SXEM"  (suallar 13-16)
--  Direktor: "Kuryer tək başına bunu edə bilməz. Kimsə sifariş verməlidir."

-- 13. Təsdiqlənmiş 'NOT_RECEIVED' iddialarını müştəri üzrə qrupla:
--     hansı müştəri neçə dəfə iddia edib və şirkətə nə qədər başa gəlib?
-- Filtr: reason_code = 'NOT_RECEIVED' və return_status = 'APPROVED'
--        və ən azı 2 iddia (having)
-- Sıralama: məbləğ azalan.
-- Nəticə: customer_id, full_name, city, register_date, claim_count, total_refund
-- >>> Neçə nəfər çıxdı? Soyadlarına, şəhərlərinə və customer_id-lərinə diqqətlə bax.

select * from return_request;
select * from orders;
select * from customer;

select
    c.customer_id,
    c.first_name || ' ' || c.last_name as full_name,
    c.city,
    c.register_date,
    count(r.return_id) as claim_count,
    sum(r.refund_amount) as total_refund
from return_request r join orders o
on r.order_id = o.order_id join customer c
on o.customer_id = c.customer_id
where r.reason_code = 'NOT_RECEIVED'
and r.return_status = 'APPROVED'
group by
    c.customer_id,
    c.first_name,
    c.last_name,
    c.city,
    c.register_date
having count(r.return_id) >= 2
order by total_refund desc;


-- 14. 13-cü sualdakı müştərilərin sifarişlərini kim çatdırıb?
--     Müştəri və kuryer üzrə sifariş sayını göstər.
-- Filtr: yalnız 13-cü sualda tapdığın müştərilər (customer_id in (...))
-- Sıralama: customer_id artan.
-- Nəticə: customer_id, full_name, courier_id, courier_name, order_count
-- >>> Həmin anbarda 3 kuryer işləyir. Sifarişlər onların arasında necə bölünüb?
--     Bu, təsadüf ola bilərmi? Bir cümlə ilə şərh yaz.

select * from orders;
select * from delivery;
select * from employee;
select * from customer;

select
    c.customer_id,
    c.first_name || ' ' || c.last_name as full_name,
    e.employee_id as courier_id,
    e.first_name || ' ' || e.last_name as courier_name,
    count(distinct o.order_id) as order_count
from customer c join orders o
on c.customer_id = o.customer_id join delivery d
on o.order_id = d.order_id join employee e
on d.courier_id = e.employee_id
where c.customer_id in (select
                            c.customer_id
                        from return_request r join orders o
                        on r.order_id = o.order_id join customer c
                        on o.customer_id = c.customer_id
                        where r.reason_code = 'NOT_RECEIVED'
                        and r.return_status = 'APPROVED'
                        group by c.customer_id
                        having count(r.return_id) >= 2
                        )
group by
    c.customer_id,
    c.first_name,
    c.last_name,
    e.employee_id,
    e.first_name,
    e.last_name
order by c.customer_id asc;

-- 10-cu sualın nəticələrinə əsasən, Ceyhun Səmədovun çatdırdığı sifarişlər üzrə NOT_RECEIVED 
-- iddialarının faizi 37,36% təşkil edir. Bu göstərici digər kuryerlərin göstəricilərindən xeyli yüksəkdir. 
-- Bu sualın nəticələri isə bu şübhəni daha da gücləndirir: 13-cü sualda müəyyən edilmiş təkrarlanan 
-- NOT_RECEIVED müraciətləri olan 5 müştərinin hamısının sifarişləri Ceyhun Səmədovla əlaqəlidir 
-- və həmin 5 müştərinin qohum olması ehtimalını yaradır (soyadına əsasən), həm də customer_id-ləri ardıcıldır, 
-- customer cədvəlindən görünür ki 15-19 iyun tarixlərində HandexMarket-in müştəri siyahısına qoşulublar.
-- Məncə, bu qədər təsadüf ola bilməz


-- 15. Ziddiyyəti rəqəmlə göstər: delivery_status = 'DELIVERED' (kuryer
--     "təhvil verdim" deyib), amma müştəri "mal əlimə çatmadı" deyib və
--     bu iddia TƏSDİQLƏNİB. Kuryerlər üzrə say və məbləğ.
-- Sıralama: məbləğ azalan.
-- Nəticə: courier_id, full_name, contradiction_count, total_loss

select * from return_request;
select * from delivery;
select * from employee;

select
    e.employee_id as courier_id,
    e.first_name || ' ' || e.last_name as full_name,
    count(*) as contradiction_count,
    sum(r.refund_amount) as total_loss
from return_request r join delivery d
on d.order_id = r.order_id join employee e
on e.employee_id = d.courier_id
where d.delivery_status = 'DELIVERED'
and r.reason_code = 'NOT_RECEIVED'
and r.return_status = 'APPROVED'
group by
    e.employee_id,
    e.first_name,
    e.last_name
order by total_loss desc;


-- 16. Şübhəli müştərilərin qeydiyyat tarixlərinə bax: onları qeydiyyat
--     tarixinə görə sırala və hər birinin ƏVVƏLKİNDƏN neçə gün sonra
--     qeydiyyatdan keçdiyini hesabla.
-- Əhatə: 13-cü sualda tapdığın müştərilər
-- İpucu: lag(register_date) over (order by register_date)
-- Nəticə: customer_id, full_name, register_date, days_after_previous
-- >>> Nəticə təsadüfə oxşayırmı?

with suspicious_customers as (
                                select
                                    c.customer_id,
                                    c.first_name,
                                    c.last_name,
                                    c.register_date
                                from return_request r join orders o
                                on r.order_id = o.order_id join customer c
                                on o.customer_id = c.customer_id
                                where r.reason_code = 'NOT_RECEIVED'
                                and r.return_status = 'APPROVED'
                                group by
                                    c.customer_id,
                                    c.first_name,
                                    c.last_name,
                                    c.register_date
                                having count(r.return_id) >= 2
                            )
select
    customer_id,
    first_name || ' ' || last_name as full_name,
    register_date,
    register_date - lag(register_date) over (order by register_date) as days_after_previous
from suspicious_customers
order by register_date asc;


--  BÖLMƏ V - ZƏRƏR

-- 17. Şirkətin ümumi zərərini iki kanal üzrə hesabla və bir nəticə
--     dəstində birləşdir (union all):
--       kanal 1 - 'ANBAR_DUZELISI'  : ŞÜBHƏLİ №1-in ADJUSTMENT hərəkətləri
--                                     (inventory_movement + product)
--       kanal 2 - 'SAXTA_QAYTARMA'  : ŞÜBHƏLİ №2-nin çatdırdığı sifarişlər
--                                     üzrə təsdiqlənmiş NOT_RECEIVED məbləği
--                                     (return_request + delivery)
-- Nəticə: channel_name, loss_amount
-- >>> İki rəqəmi topla - direktora deyəcəyin məbləğ budur.

with employee_loss as (
                        select
                            m.employee_id,
                            sum(m.quantity * p.unit_price) as total_adjusted_value
                        from inventory_movement m join product p
                        on m.product_id = p.product_id
                        where m.movement_type = 'ADJUSTMENT'
                        group by m.employee_id
                    ),
subheli_1 as (
                select employee_id
                from employee_loss
                order by total_adjusted_value asc
                fetch first 1 row only
),
courier_statistics as (
                    select
                        e.employee_id as courier_id,
                        count(distinct d.order_id) as delivered_count,
                        count(distinct case
                                        when nr.order_id is not null then d.order_id
                                        end) as not_received_count
                    from delivery d join employee e
                    on d.courier_id = e.employee_id left join(
                                                                select distinct order_id
                                                                from return_request
                                                                where reason_code = 'NOT_RECEIVED'
                                                            ) nr
                    on d.order_id = nr.order_id
                    where d.delivery_status = 'DELIVERED'
                    group by e.employee_id
                    having count(distinct d.order_id) >= 10
                ),
subheli_2 as (
                select courier_id
                from courier_statistics
                order by not_received_count / delivered_count * 100 desc
                fetch first 1 row only
            ),
approved_claims as (
                    select
                        r.order_id,
                        sum(r.refund_amount) as refund_amount
                    from return_request r
                    where r.reason_code = 'NOT_RECEIVED'
                    and r.return_status = 'APPROVED'
                    group by r.order_id
                )
select
    'ANBAR_DUZELISI' as channel_name,
    sum(-m.quantity * p.unit_price) as loss_amount
from inventory_movement m join product p
on m.product_id = p.product_id
where m.movement_type = 'ADJUSTMENT'
and m.employee_id = (
                    select employee_id
                    from subheli_1
                    )
union all
select
    'SAXTA_QAYTARMA' as channel_name,
    sum(ac.refund_amount) as loss_amount
from approved_claims ac join delivery d
on ac.order_id = d.order_id
where d.delivery_status = 'DELIVERED'
and d.courier_id = (
                    select courier_id
                    from subheli_2
                    );


--  YEKUN HESABAT (bunu SQL şərhi kimi faylın sonuna yaz)

--  Direktora 4 sualın cavabını yaz. Hər cavabın yanında HANSI SUALIN
--  nəticəsinə əsaslandığını göstər (məsələn: "sual 5 və 7-yə əsasən").
--
--  A) Anbar itkisinə görə kim məsuliyyət daşıyır? Sübut nədir?

-- Rövşən Nəbiyev — employee_id 204.
-- 5-ci suala əsasən, o, 20 ADJUSTMENT əməliyyatı ilə 72 ədəd məhsulu sistemdən silib, 
-- bu əməliyyatların pul dəyəri 20385 azn təşkil edir.
-- 6-cı və 7-ci suallara əsasən, əməliyyatların 17-si gecə növbəsində, 3-ü isə 
-- növbəsi olmayan günlərdə aparılıb.
-- 8-ci suala əsasən düzəlişlərin tarixləri və intervalları təhlil edilmişdir.

--  B) Geri qaytarma sxemində kim iştirak edir? Neçə nəfərlik qrupdur?

-- Ceyhun Səmədov — COURIER, employee_id 206 - 10-cu, 14-cü, 15-ci suallara əsasən,
-- Aygün Şükürova — SUPPORT, employee_id 208 - 12-ci suala əsasən,
-- Rövşən Nəbiyev — PICKER, employee_id 204 - 5-ci suala əsasən
-- və 13-cü sualda təsdiqlənmiş NOT_RECEIVED iddiaları olan müştərilər 
-- (5 nəfər - customer_id = 1101,1102,1103,1104,1105) -------  8 nəfərlik qrupdur

--  C) Sxem TEXNİKİ olaraq necə işləyir? (3-4 cümlə, addım-addım)

-- Anbar uçotunda ADJUSTMENT hərəkətləri və fiziki inventarizasiya fərqləri araşdırılır.
-- Çatdırılmış kimi qeyd olunan sifarişlər üzrə NOT_RECEIVED iddiaları təhlil edilir.
-- Təsdiqlənmiş qaytarmalar (Aygün Şükürova tərəfindən) və RETURN_IN hərəkətləri arasındakı əlaqə yoxlanılır.
-- Müştəri, kuryer və təsdiqləyən işçilərin məlumatları müqayisə edilərək mümkün əlaqələr araşdırılır.

--  D) Şirkətin ümumi zərəri neçə manatdır?

-- 17-ci suala əsasən = 20385 + 27920 = 48305 azn və 15-ci suala əsasən + 735 + 370 + 70 = ümumi 49480 azn zərər

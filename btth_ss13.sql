create database RikkeiClinicDB5;
use RikkeiClinicDB5;

create table Patients (
    patient_id int primary key,
    full_name varchar(100) not null,
    phone varchar(15) unique not null,
    date_of_birth date
);

create table Employees (
    employee_id int primary key,
    full_name varchar(100) not null,
    position varchar(50) not null,
    salary decimal(18,2) not null
);

create table Departments (
    dept_id int primary key,
    dept_name varchar(100) not null
);

create table Beds (
    bed_id int primary key,
    dept_id int not null,
    patient_id int default null,
    foreign key (dept_id) references Departments(dept_id),
    foreign key (patient_id) references Patients(patient_id)
);

create table Appointments (
    appointment_id int primary key,
    patient_id int not null,
    doctor_id int not null,
    appointment_date datetime not null,
    status varchar(20) not null default 'Pending',
    foreign key (patient_id) references Patients(patient_id),
    foreign key (doctor_id) references Employees(employee_id)
);

create table Inventory (
    item_id int primary key,
    item_name varchar(100) not null,
    stock_quantity int not null default 0
);

create table Medicines (
    medicine_id int primary key,
    name varchar(100) not null,
    price decimal(18,2) not null,
    stock int not null default 0
);

create table Patient_Invoices (
    patient_id int primary key,
    total_due decimal(18,2) not null default 0,
    last_updated datetime default current_timestamp,
    foreign key (patient_id) references Patients(patient_id)
);

create table Products (
    product_id int auto_increment primary key,
    name varchar(150) not null,
    price decimal(18,2) not null,
    stock int not null default 0
);

create table Services (
    service_id int primary key,
    name varchar(100) not null,
    price decimal(18,2) not null
);

create table Wallets (
    patient_id int primary key,
    balance decimal(18,2) not null default 0,
    status varchar(20) not null default 'Active',
    foreign key (patient_id) references Patients(patient_id)
);

create table Service_Usages (
    usage_id int auto_increment primary key,
    patient_id int not null,
    service_id int not null,
    actual_price decimal(18,2) default 0,
    created_at datetime default current_timestamp,
    foreign key (patient_id) references Patients(patient_id),
    foreign key (service_id) references Services(service_id)
);

insert into Patients (patient_id, full_name, phone, date_of_birth) values
(1, 'Nguyen Van An', '0901111222', '1990-05-15'),
(2, 'Tran Thi Binh', '0912222333', '1985-08-20'),
(3, 'Le Hoang Cuong', '0923333444', '2000-12-01');

insert into Employees (employee_id, full_name, position, salary) values
(101, 'Dr. Hoang Minh', 'Doctor', 20000.00),
(102, 'Dr. Lan Anh', 'Doctor', 25000.00),
(103, 'Nurse Thu Ha', 'Nurse', 12000.00);

insert into Departments (dept_id, dept_name) values
(1, 'Khoa Ngoai'),
(2, 'Khoa Noi'),
(3, 'Khoa ICU');

insert into Beds (bed_id, dept_id, patient_id) values
(101, 1, 1),
(201, 2, NULL),
(301, 3, 2);

insert into Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) values
(104, 1, 101, '2026-06-10 08:30:00', 'Pending'),
(105, 2, 102, '2026-05-01 09:00:00', 'Completed'),
(106, 3, 101, '2026-05-02 10:00:00', 'Cancelled');

insert into Inventory (item_id, item_name, stock_quantity) values
(10, 'Khau trang y te N95', 1000),
(11, 'Gang tay vo trung', 500),
(12, 'Dung dich sat khuan', 200);

insert into Medicines (medicine_id, name, price, stock) values
(1, 'Amoxicillin 500mg', 15000, 100),
(2, 'Panadol Extra', 5000, 5);

insert into Patient_Invoices (patient_id, total_due) values
(1, 1500000.00),
(2, 0),
(3, 0);

insert into Products (name, price, stock) values
('May do huyet ap Omron', 850000.00, 20),
('May do duong huyet', 450000.00, 15);

insert into Services (service_id, name, price) values
(1, 'Sieu am o bung', 200000.00),
(2, 'Xet nghiem mau', 150000.00),
(3, 'Chup X-Quang', 250000.00);

insert into Wallets (patient_id, balance, status) values
(1, 500000.00, 'Active'),
(2, 50000.00, 'Active'),
(3, 1000000.00, 'Inactive');

/* PHÂN TÍCH & GIẢI PHÁP:
- Sự kiện: before insert trên bảng Service_Usages để kiểm tra điều kiện ví và gán giá dịch vụ trước khi lưu bản ghi.
- Biến cục bộ: 
    + v_service_price: hứng đơn giá từ bảng Services.
    + v_wallet_balance: hứng số dư hiện tại từ bảng Wallets.
    + v_wallet_status: hứng trạng thái Active/Inactive của ví.
- Luồng logic: 
    1. Tra cứu thông tin dịch vụ và ví dựa trên NEW.patient_id và NEW.service_id.
    2. Kiểm tra v_wallet_status: nếu 'Inactive' thì signal lỗi.
    3. So sánh v_wallet_balance với v_service_price: nếu nhỏ hơn thì signal lỗi.
    4. Nếu hợp lệ: gán NEW.actual_price = v_service_price và trừ tiền trong bảng Wallets.
*/

delimiter //
create trigger trg_AutoDeductWallet
before insert on Service_Usages
for each row
begin
    declare v_service_price decimal(18,2);
    declare v_wallet_balance decimal(18,2);
    declare v_wallet_status varchar(20);

    select price into v_service_price from Services where service_id = NEW.service_id;
    
    select balance, status into v_wallet_balance, v_wallet_status 
    from Wallets where patient_id = NEW.patient_id;

    if v_wallet_status = 'Inactive' then
        signal sqlstate '45000' set message_text = 'Thất bại: Ví trả trước đang bị khóa';
    end if;

    if v_wallet_balance < v_service_price then
        signal sqlstate '45000' set message_text = 'Thất bại: Số dư ví không đủ để thanh toán';
    end if;

    set NEW.actual_price = v_service_price;

    update Wallets 
    set balance = balance - v_service_price 
    where patient_id = NEW.patient_id;
end //
delimiter ;

insert into Service_Usages (patient_id, service_id) values (1, 1);
select * from Wallets where patient_id = 1;

select * from Service_Usages;
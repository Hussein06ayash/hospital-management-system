-- =====================================================================
-- Hospital Management Database System
-- 04_seed_data.sql - fictional sample records (275 rows, at least 20 in each of the 12 tables)
-- Run after 02 so that triggers compute room status, medication stock
-- and bill payment status while the rows are inserted.
-- =====================================================================

insert into public.department (department_id, department_name, location, contact_info) values
(1, 'Cardiology', 'Building A - Floor 2', '01-555-201'),
(2, 'Pediatrics', 'Building B - Floor 1', '01-555-102'),
(3, 'Emergency', 'Main Building - Ground Floor', '01-555-911'),
(4, 'Orthopedics', 'Building A - Floor 3', '01-555-304'),
(5, 'Neurology', 'Building C - Floor 2', '01-555-502'),
(6, 'Oncology', 'Building C - Floor 3', '01-555-603'),
(7, 'Radiology', 'Main Building - Floor 1', '01-555-701'),
(8, 'Dermatology', 'Building B - Floor 2', '01-555-802'),
(9, 'Gastroenterology', 'Building A - Floor 4', '01-555-904'),
(10, 'Pulmonology', 'Building C - Floor 1', '01-555-110'),
(11, 'Nephrology', 'Building A - Floor 1', '01-555-121'),
(12, 'Urology', 'Building B - Floor 3', '01-555-132'),
(13, 'Ophthalmology', 'Building D - Floor 1', '01-555-143'),
(14, 'Otolaryngology (ENT)', 'Building D - Floor 2', '01-555-154'),
(15, 'Psychiatry', 'Building E - Floor 1', '01-555-165'),
(16, 'Obstetrics and Gynecology', 'Building B - Floor 4', '01-555-176'),
(17, 'General Surgery', 'Main Building - Floor 3', '01-555-187'),
(18, 'Internal Medicine', 'Main Building - Floor 2', '01-555-198'),
(19, 'Endocrinology', 'Building A - Floor 5', '01-555-219'),
(20, 'Anesthesiology', 'Main Building - Floor 3', '01-555-230');

insert into public.doctor (doctor_id, name, specialization, phone_number, email, department_id) values
(1, 'Rana Khoury', 'Cardiologist', '70-111-201', 'rana.khoury@hospital.com', 1),
(2, 'Karim Haddad', 'Pediatrician', '70-111-202', 'karim.haddad@hospital.com', 2),
(3, 'Maya Nassar', 'Emergency Physician', '70-111-203', 'maya.nassar@hospital.com', 3),
(4, 'Omar Saleh', 'Orthopedic Surgeon', '70-111-204', 'omar.saleh@hospital.com', 4),
(5, 'Lina Daher', 'Cardiologist', '70-111-205', 'lina.daher@hospital.com', 1),
(6, 'Hadi Mrad', 'Neurologist', '70-111-206', 'hadi.mrad@hospital.com', 5),
(7, 'Nadia Sleiman', 'Oncologist', '70-111-207', 'nadia.sleiman@hospital.com', 6),
(8, 'Fadi Zein', 'Radiologist', '70-111-208', 'fadi.zein@hospital.com', 7),
(9, 'Rita Gemayel', 'Dermatologist', '70-111-209', 'rita.gemayel@hospital.com', 8),
(10, 'Bassel Hijazi', 'Gastroenterologist', '70-111-210', 'bassel.hijazi@hospital.com', 9),
(11, 'Mona Itani', 'Pulmonologist', '70-111-211', 'mona.itani@hospital.com', 10),
(12, 'Ziad Chamoun', 'Nephrologist', '70-111-212', 'ziad.chamoun@hospital.com', 11),
(13, 'Hiba Tannous', 'Urologist', '70-111-213', 'hiba.tannous@hospital.com', 12),
(14, 'Tarek Moussa', 'Ophthalmologist', '70-111-214', 'tarek.moussa@hospital.com', 13),
(15, 'Layal Bou Saab', 'ENT Specialist', '70-111-215', 'layal.bousaab@hospital.com', 14),
(16, 'Walid Harb', 'Psychiatrist', '70-111-216', 'walid.harb@hospital.com', 15),
(17, 'Carla Azar', 'Obstetrician-Gynecologist', '70-111-217', 'carla.azar@hospital.com', 16),
(18, 'Samer Daou', 'General Surgeon', '70-111-218', 'samer.daou@hospital.com', 17),
(19, 'Joelle Rizk', 'Internist', '70-111-219', 'joelle.rizk@hospital.com', 18),
(20, 'Imad Fakhoury', 'Endocrinologist', '70-111-220', 'imad.fakhoury@hospital.com', 19),
(21, 'Nisrine Halabi', 'Anesthesiologist', '70-111-221', 'nisrine.halabi@hospital.com', 20),
(22, 'Georges Abi Nader', 'Pediatrician', '70-111-222', 'georges.abinader@hospital.com', 2),
(23, 'Yasmine Saab', 'Emergency Physician', '70-111-223', 'yasmine.saab@hospital.com', 3),
(24, 'Khaled Barakat', 'Orthopedic Surgeon', '70-111-224', 'khaled.barakat@hospital.com', 4),
(25, 'Petra Wakim', 'Neurologist', '70-111-225', 'petra.wakim@hospital.com', 5);

update public.department set manager_doctor_id = 1 where department_id = 1;
update public.department set manager_doctor_id = 2 where department_id = 2;
update public.department set manager_doctor_id = 3 where department_id = 3;
update public.department set manager_doctor_id = 4 where department_id = 4;
update public.department d
set manager_doctor_id = v.doctor_id
from (values (5, 6), (6, 7), (7, 8), (8, 9), (9, 10), (10, 11), (11, 12), (12, 13), (13, 14), (14, 15),
             (15, 16), (16, 17), (17, 18), (18, 19), (19, 20), (20, 21)) as v(department_id, doctor_id)
where d.department_id = v.department_id;

insert into public.patient (patient_id, name, date_of_birth, gender, phone_number, address, blood_type, emergency_contact) values
(1, 'Ahmad Mansour', '1988-04-15', 'Male', '71-222-301', 'Beirut', 'O+', 'Nour Mansour 03-441-201'),
(2, 'Sara Hamdan', '1995-09-23', 'Female', '71-222-302', 'Saida', 'A+', 'Ali Hamdan 03-441-202'),
(3, 'Joseph Aoun', '1972-01-08', 'Male', '71-222-303', 'Jounieh', 'B-', 'Mira Aoun 03-441-203'),
(4, 'Lea Fares', '2016-06-12', 'Female', '71-222-304', 'Beirut', 'AB+', 'Rita Fares 03-441-204'),
(5, 'Rami Khalil', '2001-11-02', 'Male', '71-222-305', 'Aley', 'O-', 'Sami Khalil 03-441-205'),
(6, 'Dina Saad', '1983-03-30', 'Female', '71-222-306', 'Tripoli', 'A-', 'Hadi Saad 03-441-206'),
(7, 'Nour Hammoud', '1979-07-19', 'Female', '71-333-407', 'Beirut', 'O+', 'Bilal Hammoud 03-551-407'),
(8, 'Elie Sfeir', '1965-02-11', 'Male', '71-333-408', 'Zahle', 'A+', 'Maya Sfeir 03-551-408'),
(9, 'Yara Haidar', '1999-12-01', 'Female', '71-333-409', 'Nabatieh', 'B+', 'Ali Haidar 03-551-409'),
(10, 'Michel Abboud', '1958-05-27', 'Male', '71-333-410', 'Byblos', 'O-', 'Claire Abboud 03-551-410'),
(11, 'Rania Chehab', '1987-08-14', 'Female', '71-333-411', 'Baabda', 'AB-', 'Samir Chehab 03-551-411'),
(12, 'Hassan Jaber', '1975-03-03', 'Male', '71-333-412', 'Tyre', 'A-', 'Fatima Jaber 03-551-412'),
(13, 'Celine Maalouf', '2010-10-10', 'Female', '71-333-413', 'Zgharta', 'O+', 'Pierre Maalouf 03-551-413'),
(14, 'Antoine Nakhle', '1949-01-22', 'Male', '71-333-414', 'Batroun', 'B+', 'Josephine Nakhle 03-551-414'),
(15, 'Zeina Kanaan', '1992-06-30', 'Female', '71-333-415', 'Beirut', 'A+', 'Rami Kanaan 03-551-415'),
(16, 'Mahmoud Yassine', '1968-11-09', 'Male', '71-333-416', 'Baalbek', 'O+', 'Samira Yassine 03-551-416'),
(17, 'Lara Ghanem', '2004-02-18', 'Female', '71-333-417', 'Broummana', 'AB+', 'Nadim Ghanem 03-551-417'),
(18, 'Fouad Hobeika', '1983-09-05', 'Male', '71-333-418', 'Jounieh', 'A-', 'Mireille Hobeika 03-551-418'),
(19, 'Mariam Assaf', '2019-04-25', 'Female', '71-333-419', 'Saida', 'O+', 'Ahmad Assaf 03-551-419'),
(20, 'Wissam Darwish', '1971-12-12', 'Male', '71-333-420', 'Tripoli', 'B-', 'Hoda Darwish 03-551-420'),
(21, 'Hala Raad', '1960-07-07', 'Female', '71-333-421', 'Aley', 'O-', 'Karim Raad 03-551-421'),
(22, 'Ramzi Tohme', '1994-01-29', 'Male', '71-333-422', 'Beirut', 'A+', 'Lina Tohme 03-551-422'),
(23, 'Souad Merhi', '1955-10-17', 'Female', '71-333-423', 'Nabatieh', 'B+', 'Hussein Merhi 03-551-423'),
(24, 'Tony Freiha', '1989-05-08', 'Male', '71-333-424', 'Zahle', 'O+', 'Grace Freiha 03-551-424'),
(25, 'Ghada Najjar', '1977-03-21', 'Female', '71-333-425', 'Beirut', 'AB+', 'Fadi Najjar 03-551-425'),
(26, 'Ali Fadlallah', '2012-08-30', 'Male', '71-333-426', 'Tyre', 'A+', 'Zahra Fadlallah 03-551-426'),
(27, 'Noura Shams', '1997-11-11', 'Female', '71-333-427', 'Byblos', 'O-', 'Tarek Shams 03-551-427'),
(28, 'Marwan Kassab', '1952-06-16', 'Male', '71-333-428', 'Batroun', 'A-', 'Nada Kassab 03-551-428'),
(29, 'Sandra Rahme', '1986-09-09', 'Female', '71-333-429', 'Jounieh', 'B-', 'Charbel Rahme 03-551-429'),
(30, 'Bilal Sabbagh', '2001-04-04', 'Male', '71-333-430', 'Saida', 'O+', 'Amal Sabbagh 03-551-430');

insert into public.room (room_number, room_type, floor, capacity, availability_status) values
('A201', 'Private', 2, 1, 'Available'),
('A202', 'Shared', 2, 2, 'Available'),
('A301', 'Surgery Recovery', 3, 2, 'Available'),
('B101', 'Pediatric', 1, 2, 'Available'),
('E001', 'Emergency', 0, 1, 'Available'),
('E002', 'Emergency', 0, 1, 'Maintenance'),
('A203', 'Private', 2, 1, 'Available'),
('A204', 'Shared', 2, 2, 'Available'),
('A302', 'Surgery Recovery', 3, 2, 'Available'),
('A303', 'Private', 3, 1, 'Available'),
('B102', 'Pediatric', 1, 2, 'Available'),
('B103', 'Pediatric', 1, 1, 'Available'),
('B201', 'Maternity', 2, 2, 'Available'),
('B202', 'Maternity', 2, 1, 'Available'),
('C101', 'Intensive Care', 1, 1, 'Available'),
('C102', 'Intensive Care', 1, 1, 'Available'),
('C201', 'Neurology Ward', 2, 3, 'Available'),
('C202', 'Oncology Ward', 2, 2, 'Available'),
('D101', 'General Ward', 1, 4, 'Available'),
('D102', 'General Ward', 1, 4, 'Available');

insert into public.appointment (appointment_id, patient_id, doctor_id, appointment_datetime, reason_for_visit, status) values
(1, 1, 1, '2026-12-01 10:00:00+02', 'Chest discomfort follow-up', 'Scheduled'),
(2, 2, 5, '2026-12-01 11:30:00+02', 'Blood pressure check', 'Scheduled'),
(3, 4, 2, '2026-12-02 09:00:00+02', 'Seasonal fever', 'Scheduled'),
(4, 3, 4, '2026-11-15 14:00:00+02', 'Knee pain examination', 'Completed'),
(5, 5, 3, '2026-11-20 18:00:00+02', 'Minor sports injury', 'Completed'),
(6, 6, 1, '2026-12-03 13:00:00+02', 'Cardiac test review', 'Scheduled'),
(7, 7, 10, '2026-09-08 10:00:00+03', 'Abdominal pain', 'Completed'),
(8, 8, 1, '2026-09-19 11:00:00+03', 'Shortness of breath on exertion', 'Completed'),
(9, 9, 9, '2026-09-29 15:30:00+03', 'Skin rash', 'Completed'),
(10, 11, 14, '2026-10-05 09:30:00+03', 'Blurred vision', 'Completed'),
(11, 12, 19, '2026-10-01 12:00:00+03', 'Fatigue and weight loss', 'Completed'),
(12, 15, 17, '2026-10-09 10:30:00+03', 'Pregnancy check-up', 'Completed'),
(13, 17, 15, '2026-10-14 16:00:00+03', 'Ear pain', 'Completed'),
(14, 18, 13, '2026-10-20 11:30:00+03', 'Kidney stone pain', 'Completed'),
(15, 22, 16, '2026-10-28 14:00:00+02', 'Sleep problems', 'Completed'),
(16, 25, 20, '2026-11-04 09:00:00+02', 'Thyroid follow-up', 'Completed'),
(17, 27, 8, '2026-11-10 13:30:00+02', 'Chest X-ray', 'Completed'),
(18, 9, 9, '2026-11-17 15:00:00+02', 'Rash follow-up', 'Completed'),
(19, 20, 6, '2026-11-02 10:00:00+02', 'Headache follow-up', 'Cancelled'),
(20, 24, 24, '2026-11-25 12:00:00+02', 'Post-surgery check', 'Cancelled'),
(21, 7, 10, '2026-12-04 10:00:00+02', 'Endoscopy results', 'Scheduled'),
(22, 11, 14, '2026-12-08 09:30:00+02', 'Eye pressure test', 'Scheduled'),
(23, 13, 22, '2026-12-09 16:30:00+02', 'Vaccination', 'Scheduled'),
(24, 17, 15, '2026-12-10 11:00:00+02', 'Hearing test', 'Scheduled'),
(25, 22, 16, '2026-12-11 14:00:00+02', 'Therapy session', 'Scheduled'),
(26, 24, 24, '2026-12-14 12:00:00+02', 'Post-surgery check', 'Scheduled'),
(27, 25, 20, '2026-12-16 09:00:00+02', 'Blood sugar review', 'Scheduled'),
(28, 27, 11, '2026-12-17 10:30:00+02', 'Breathing test', 'Scheduled'),
(29, 30, 23, '2026-12-18 15:00:00+02', 'Wound check', 'Scheduled'),
(30, 3, 4, '2026-12-21 09:00:00+02', 'Knee follow-up', 'Scheduled');

insert into public.admission (admission_id, patient_id, doctor_id, room_number, admission_date, discharge_date) values
(1, 3, 4, 'A301', '2026-11-15', '2026-11-18'),
(2, 5, 3, 'E001', '2026-11-20', '2026-11-20'),
(3, 1, 1, 'A201', '2026-11-22', null),
(4, 14, 18, 'A302', '2026-11-26', null),
(5, 21, 7, 'C202', '2026-11-24', null),
(6, 16, 11, 'D101', '2026-11-27', null),
(7, 28, 12, 'D101', '2026-11-28', null),
(8, 19, 22, 'B102', '2026-11-29', null),
(9, 10, 6, 'C201', '2026-11-25', null),
(10, 29, 17, 'B201', '2026-11-30', null),
(11, 23, 5, 'C101', '2026-11-30', null),
(12, 7, 10, 'D102', '2026-09-10', '2026-09-14'),
(13, 8, 1, 'A203', '2026-09-21', '2026-09-25'),
(14, 12, 19, 'D102', '2026-10-02', '2026-10-06'),
(15, 15, 17, 'B202', '2026-10-12', '2026-10-15'),
(16, 24, 24, 'A301', '2026-10-18', '2026-10-23'),
(17, 26, 22, 'B103', '2026-10-27', '2026-10-30'),
(18, 20, 6, 'C201', '2026-11-03', '2026-11-09'),
(19, 30, 23, 'E001', '2026-11-08', '2026-11-08'),
(20, 13, 2, 'B101', '2026-11-12', '2026-11-14');

insert into public.medical_record (record_id, patient_id, doctor_id, diagnosis, treatment_details, medical_notes, record_date) values
(1, 1, 1, 'Hypertension', 'Daily medication and low-salt diet', 'Review after one month', '2026-10-20'),
(2, 2, 5, 'Mild arrhythmia', 'Monitoring and blood tests', 'No urgent symptoms', '2026-10-27'),
(3, 3, 4, 'Meniscus injury', 'Arthroscopy and physiotherapy', 'Recovery progressing normally', '2026-11-15'),
(4, 4, 2, 'Viral infection', 'Rest, fluids and fever control', 'Parent informed about warning signs', '2026-11-05'),
(5, 5, 3, 'Ankle sprain', 'Ice, compression and pain relief', 'No fracture on X-ray', '2026-11-20'),
(6, 1, 1, 'Chest pain observation', 'ECG and blood testing', 'Patient kept for observation', '2026-11-22'),
(7, 7, 10, 'Gastritis', 'Stomach-acid medication for eight weeks', 'Avoid spicy food', '2026-09-08'),
(8, 8, 1, 'Stable angina', 'Beta blocker and stress test', 'Admitted for monitoring', '2026-09-21'),
(9, 9, 9, 'Contact dermatitis', 'Steroid cream', null, '2026-09-29'),
(10, 11, 14, 'Early glaucoma', 'Eye drops every evening', 'Repeat pressure test in December', '2026-10-05'),
(11, 12, 19, 'Iron deficiency anemia', 'Iron tablets and diet advice', null, '2026-10-02'),
(12, 15, 17, 'Pregnancy, 38 weeks', 'Routine monitoring', 'Admitted for delivery on 2026-10-12', '2026-10-09'),
(13, 17, 15, 'Middle ear infection', 'Antibiotic course', null, '2026-10-14'),
(14, 18, 13, 'Kidney stone (5 mm)', 'Pain relief and fluids', 'Stone expected to pass naturally', '2026-10-20'),
(15, 24, 24, 'Fractured wrist', 'Surgical fixation', 'Cast for six weeks', '2026-10-18'),
(16, 26, 22, 'Pneumonia', 'Antibiotics through a drip', 'Discharged in good condition', '2026-10-27'),
(17, 20, 6, 'Migraine', 'Preventive medication', 'Keep a headache diary', '2026-11-03'),
(18, 30, 23, 'Hand cut', 'Stitches and tetanus shot', 'Remove stitches in 10 days', '2026-11-08'),
(19, 13, 2, 'Asthma attack', 'Nebulizer and inhaled steroid', null, '2026-11-12'),
(20, 14, 18, 'Gallstones', 'Keyhole gallbladder removal', 'Admitted for surgery', '2026-11-26'),
(21, 21, 7, 'Breast cancer, stage II', 'Chemotherapy cycle 3', 'Tolerating treatment well', '2026-11-24'),
(22, 16, 11, 'COPD flare-up', 'Oxygen and inhalers', null, '2026-11-27'),
(23, 28, 12, 'Chronic kidney disease', 'Dialysis three times a week', 'Monitor potassium', '2026-11-28'),
(24, 10, 6, 'Mild stroke', 'Clot-prevention medicine and rehabilitation', 'Speech improving', '2026-11-25'),
(25, 25, 20, 'Underactive thyroid', 'Thyroid hormone tablet daily', 'Recheck blood test in six weeks', '2026-11-04');

insert into public.prescription (prescription_id, patient_id, doctor_id, prescription_date) values
(1, 1, 1, '2026-10-20'),
(2, 3, 4, '2026-11-18'),
(3, 4, 2, '2026-11-05'),
(4, 5, 3, '2026-11-20'),
(5, 7, 10, '2026-09-08'),
(6, 8, 1, '2026-09-25'),
(7, 9, 9, '2026-09-29'),
(8, 11, 14, '2026-10-05'),
(9, 12, 19, '2026-10-06'),
(10, 17, 15, '2026-10-14'),
(11, 18, 13, '2026-10-20'),
(12, 24, 24, '2026-10-23'),
(13, 26, 22, '2026-10-30'),
(14, 20, 6, '2026-11-03'),
(15, 30, 23, '2026-11-08'),
(16, 13, 2, '2026-11-14'),
(17, 25, 20, '2026-11-04'),
(18, 21, 7, '2026-11-24'),
(19, 16, 11, '2026-11-27'),
(20, 10, 6, '2026-11-25');

insert into public.medication (medication_id, medication_name, description, quantity_available) values
(1, 'Amlodipine 5 mg', 'Blood pressure medication', 50),
(2, 'Paracetamol 500 mg', 'Pain and fever relief', 100),
(3, 'Amoxicillin 500 mg', 'Antibiotic capsules', 40),
(4, 'Ibuprofen 400 mg', 'Anti-inflammatory pain relief', 75),
(5, 'Aspirin 81 mg', 'Low-dose antiplatelet medication', 60),
(6, 'Diclofenac Gel', 'Topical pain relief', 30),
(7, 'Omeprazole 20 mg', 'Reduces stomach acid', 120),
(8, 'Bisoprolol 5 mg', 'Beta blocker for heart rate and angina', 80),
(9, 'Hydrocortisone 1% Cream', 'Steroid cream for skin inflammation', 45),
(10, 'Latanoprost Eye Drops', 'Lowers eye pressure', 35),
(11, 'Ferrous Sulfate 325 mg', 'Iron supplement', 150),
(12, 'Amoxicillin-Clavulanate 625 mg', 'Broad-spectrum antibiotic', 60),
(13, 'Tamsulosin 0.4 mg', 'Helps pass kidney stones', 40),
(14, 'Tramadol 50 mg', 'Relief for moderate pain', 55),
(15, 'Salbutamol Inhaler', 'Quick relief of asthma symptoms', 70),
(16, 'Sumatriptan 50 mg', 'Migraine relief', 30),
(17, 'Levothyroxine 50 mcg', 'Thyroid hormone replacement', 90),
(18, 'Ondansetron 4 mg', 'Prevents nausea', 65),
(19, 'Budesonide Inhaler', 'Inhaled steroid for asthma and COPD', 50),
(20, 'Clopidogrel 75 mg', 'Prevents blood clots', 85);

insert into public.prescription_item (prescription_item_id, prescription_id, medication_id, dosage, frequency, start_date, end_date, quantity) values
(1, 1, 1, '5 mg', 'Once daily', '2026-10-20', '2027-01-20', 1),
(2, 1, 5, '81 mg', 'Once daily', '2026-10-20', '2027-01-20', 1),
(3, 2, 4, '400 mg', 'Twice daily after food', '2026-11-18', '2026-11-25', 1),
(4, 3, 2, '500 mg', 'Every 8 hours when needed', '2026-11-05', '2026-11-10', 1),
(5, 4, 6, 'Apply thin layer', 'Three times daily', '2026-11-20', '2026-11-27', 1),
(6, 5, 7, '20 mg', 'Once daily before breakfast', '2026-09-08', '2026-11-03', 2),
(7, 6, 8, '5 mg', 'Once daily', '2026-09-25', '2026-12-25', 3),
(8, 6, 20, '75 mg', 'Once daily', '2026-09-25', '2026-12-25', 3),
(9, 7, 9, 'Thin layer', 'Twice daily', '2026-09-29', '2026-10-13', 1),
(10, 8, 10, '1 drop in each eye', 'Every evening', '2026-10-05', '2027-01-05', 2),
(11, 9, 11, '325 mg', 'Once daily', '2026-10-06', '2027-01-06', 3),
(12, 10, 12, '625 mg', 'Twice daily', '2026-10-14', '2026-10-21', 1),
(13, 11, 13, '0.4 mg', 'Once daily', '2026-10-20', '2026-11-03', 1),
(14, 11, 14, '50 mg', 'When needed for pain', '2026-10-20', '2026-10-27', 1),
(15, 12, 14, '50 mg', 'Every 8 hours when needed', '2026-10-23', '2026-10-30', 1),
(16, 13, 12, '312 mg', 'Twice daily', '2026-10-30', '2026-11-06', 1),
(17, 14, 16, '50 mg', 'At the start of a migraine', '2026-11-03', '2026-12-03', 1),
(18, 15, 4, '400 mg', 'Three times daily after food', '2026-11-08', '2026-11-13', 1),
(19, 16, 15, '2 puffs', 'When needed', '2026-11-14', '2027-02-14', 1),
(20, 16, 19, '1 puff', 'Twice daily', '2026-11-14', '2027-02-14', 1),
(21, 17, 17, '50 mcg', 'Once daily before breakfast', '2026-11-04', '2027-02-04', 3),
(22, 18, 18, '4 mg', 'Before each chemotherapy session', '2026-11-24', '2026-12-24', 2),
(23, 19, 19, '2 puffs', 'Twice daily', '2026-11-27', '2027-02-27', 1),
(24, 19, 3, '500 mg', 'Three times daily', '2026-11-27', '2026-12-04', 1),
(25, 20, 20, '75 mg', 'Once daily', '2026-11-25', '2027-02-25', 2);

insert into public.bill (bill_id, patient_id, appointment_id, admission_id, prescription_id, total_amount, issue_date, payment_status) values
(1, 1, 1, null, null, 75.00, '2026-11-23', 'Unpaid'),
(2, 3, null, 1, null, 1350.00, '2026-11-18', 'Unpaid'),
(3, 4, null, null, 3, 45.00, '2026-11-05', 'Unpaid'),
(4, 5, null, 2, null, 180.00, '2026-11-20', 'Unpaid'),
(5, 2, 2, null, null, 60.00, '2026-11-23', 'Unpaid'),
(6, 7, 7, null, null, 90.00, '2026-09-08', 'Unpaid'),
(7, 8, null, 13, null, 2400.00, '2026-09-25', 'Unpaid'),
(8, 9, 9, null, null, 70.00, '2026-09-29', 'Unpaid'),
(9, 11, 10, null, null, 85.00, '2026-10-05', 'Unpaid'),
(10, 12, null, 14, null, 1650.00, '2026-10-06', 'Unpaid'),
(11, 15, null, 15, null, 3200.00, '2026-10-15', 'Unpaid'),
(12, 17, null, null, 10, 25.00, '2026-10-14', 'Unpaid'),
(13, 18, 14, null, null, 95.00, '2026-10-20', 'Unpaid'),
(14, 24, null, 16, null, 4100.00, '2026-10-23', 'Unpaid'),
(15, 26, null, 17, null, 1900.00, '2026-10-30', 'Unpaid'),
(16, 20, null, 18, null, 2750.00, '2026-11-09', 'Unpaid'),
(17, 30, null, 19, null, 220.00, '2026-11-08', 'Unpaid'),
(18, 13, null, 20, null, 980.00, '2026-11-14', 'Unpaid'),
(19, 25, 16, null, null, 80.00, '2026-11-04', 'Unpaid'),
(20, 21, null, null, 18, 140.00, '2026-11-24', 'Unpaid');

insert into public.payment (payment_id, bill_id, payment_date, amount_paid, payment_method) values
(1, 2, '2026-11-18', 500.00, 'Insurance'),
(2, 2, '2026-11-19', 350.00, 'Card'),
(3, 3, '2026-11-05', 45.00, 'Cash'),
(4, 4, '2026-11-20', 180.00, 'Card'),
(5, 6, '2026-09-08', 90.00, 'Cash'),
(6, 7, '2026-09-25', 2000.00, 'Insurance'),
(7, 7, '2026-10-10', 400.00, 'Bank Transfer'),
(8, 8, '2026-09-29', 70.00, 'Card'),
(9, 9, '2026-10-05', 40.00, 'Cash'),
(10, 10, '2026-10-06', 1200.00, 'Insurance'),
(11, 11, '2026-10-15', 3200.00, 'Insurance'),
(12, 12, '2026-10-14', 25.00, 'Cash'),
(13, 13, '2026-10-21', 95.00, 'Card'),
(14, 14, '2026-10-23', 3000.00, 'Insurance'),
(15, 14, '2026-11-15', 600.00, 'Bank Transfer'),
(16, 15, '2026-10-30', 1900.00, 'Insurance'),
(17, 16, '2026-11-10', 1500.00, 'Insurance'),
(18, 17, '2026-11-08', 220.00, 'Card'),
(19, 19, '2026-11-04', 80.00, 'Cash'),
(20, 20, '2026-11-25', 70.00, 'Card');

select setval(pg_get_serial_sequence('public.department', 'department_id'), (select max(department_id) from public.department), true);
select setval(pg_get_serial_sequence('public.doctor', 'doctor_id'), (select max(doctor_id) from public.doctor), true);
select setval(pg_get_serial_sequence('public.patient', 'patient_id'), (select max(patient_id) from public.patient), true);
select setval(pg_get_serial_sequence('public.appointment', 'appointment_id'), (select max(appointment_id) from public.appointment), true);
select setval(pg_get_serial_sequence('public.admission', 'admission_id'), (select max(admission_id) from public.admission), true);
select setval(pg_get_serial_sequence('public.medical_record', 'record_id'), (select max(record_id) from public.medical_record), true);
select setval(pg_get_serial_sequence('public.prescription', 'prescription_id'), (select max(prescription_id) from public.prescription), true);
select setval(pg_get_serial_sequence('public.medication', 'medication_id'), (select max(medication_id) from public.medication), true);
select setval(pg_get_serial_sequence('public.prescription_item', 'prescription_item_id'), (select max(prescription_item_id) from public.prescription_item), true);
select setval(pg_get_serial_sequence('public.bill', 'bill_id'), (select max(bill_id) from public.bill), true);
select setval(pg_get_serial_sequence('public.payment', 'payment_id'), (select max(payment_id) from public.payment), true);

-- Payment status is calculated by triggers; the 'Unpaid' values above are
-- replaced automatically while the payments are inserted.

-- Verification (from the original 04_verify_setup.sql)
select 'department' as table_name, count(*) as row_count from public.department
union all select 'doctor', count(*) from public.doctor
union all select 'patient', count(*) from public.patient
union all select 'room', count(*) from public.room
union all select 'appointment', count(*) from public.appointment
union all select 'admission', count(*) from public.admission
union all select 'medical_record', count(*) from public.medical_record
union all select 'prescription', count(*) from public.prescription
union all select 'medication', count(*) from public.medication
union all select 'prescription_item', count(*) from public.prescription_item
union all select 'bill', count(*) from public.bill
union all select 'payment', count(*) from public.payment
order by table_name;

select room_number, availability_status
from public.room
order by room_number;

select bill_id, payment_status, total_amount, amount_paid, balance
from public.bill_balance
order by bill_id;

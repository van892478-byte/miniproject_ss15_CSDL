CREATE DATABASE  Mini_Social_Network ; 
USE Mini_Social_Network ; 

CREATE TABLE Users(
	user_id INT PRIMARY KEY  AUTO_INCREMENT , 
	username VARCHAR(50) NOT NULL  UNIQUE , 
	password VARCHAR(255) NOT NULL , 
	email VARCHAR(100) UNIQUE NOT NULL , 
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP 
); 

CREATE TABLE Posts(
	post_id INT PRIMARY KEY  AUTO_INCREMENT , 
	user_id INT , 
	content TEXT NOT NULL , 
    like_count INT DEFAULT 0 , 
    comment_count INT DEFAULT 0 , 
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP , 
    FOREIGN KEY (user_id) REFERENCES Users(user_id) 
); 

CREATE TABLE Comments(
	comment_id INT PRIMARY KEY  AUTO_INCREMENT , 
	post_id INT , 
	user_id INT , 
	content TEXT NOT NULL , 
	created_at  DATETIME DEFAULT CURRENT_TIMESTAMP , 
    FOREIGN KEY (user_id) REFERENCES Users(user_id), 
    FOREIGN KEY (post_id) REFERENCES Posts(post_id)
); 
-- F01 — Đăng ký thành viên
DELIMITER $$

CREATE PROCEDURE RegisterUser(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN

    IF EXISTS (
        SELECT 1
        FROM Users
        WHERE username = p_username
           OR email = p_email
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Username hoặc Email đã tồn tại';
    ELSE
        INSERT INTO Users(
            username,
            password,
            email
        )
        VALUES(
            p_username,
            SHA2(p_password,256),
            p_email
        );
    END IF;
END $$
DELIMITER ;
-- F02 - ĐĂNG BÀI VIẾT
DELIMITER $$

CREATE PROCEDURE CreatePost(

    IN p_user_id INT,
    IN p_content TEXT

)

BEGIN

    INSERT INTO Posts(
        user_id,
        content
    )
    VALUES(
        p_user_id,
        p_content
    );

    SELECT 'Đăng bài thành công!'
    AS message;

END $$

DELIMITER ;
-- F03 - THÍCH / HỦY THÍCH BÀI VIẾT
DELIMITER $$

CREATE TRIGGER trg_after_like

AFTER INSERT ON Likes

FOR EACH ROW

BEGIN

    UPDATE Posts

    SET like_count = like_count + 1

    WHERE post_id = NEW.post_id;

END $$

DELIMITER ;

DELIMITER $$

CREATE TRIGGER trg_after_unlike

AFTER DELETE ON Likes

FOR EACH ROW

BEGIN

    UPDATE Posts

    SET like_count = like_count - 1

    WHERE post_id = OLD.post_id;

END $$

DELIMITER ;
-- F04 - GỬI LỜI MỜI KẾT BẠN
DELIMITER $$

CREATE TRIGGER trg_prevent_reverse_request

BEFORE INSERT ON Friendships

FOR EACH ROW

BEGIN

    IF EXISTS(

        SELECT 1

        FROM Friendships

        WHERE sender_id = NEW.receiver_id

        AND receiver_id = NEW.sender_id

    ) THEN

        SIGNAL SQLSTATE '45000'

        SET MESSAGE_TEXT =
        'Đã tồn tại lời mời kết bạn ngược chiều!';

    END IF;

END $$

DELIMITER ;
-- F05 - CHẤP NHẬN / HỦY KẾT BẠN
DELIMITER $$

CREATE PROCEDURE AcceptFriendRequest(

    IN p_sender_id INT,
    IN p_receiver_id INT

)

BEGIN

    UPDATE Friendships

    SET status = 'accepted'

    WHERE sender_id = p_sender_id

    AND receiver_id = p_receiver_id;

END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE CancelFriendRequest(

    IN p_sender_id INT,
    IN p_receiver_id INT

)

BEGIN

    DELETE FROM Friendships

    WHERE sender_id = p_sender_id

    AND receiver_id = p_receiver_id;

END $$

DELIMITER ;
-- F06 - XEM THÔNG TIN NGƯỜI DÙNG
CREATE VIEW vw_UserProfile AS

SELECT

    user_id,
    username,
    email,
    created_at

FROM Users;
-- F07 - TÌM KIẾM BÀI VIẾT
ALTER TABLE Posts

ADD FULLTEXT(content);

SELECT *

FROM Posts

WHERE MATCH(content)

AGAINST('hello');
-- F08 - BÁO CÁO HOẠT ĐỘNG
CREATE VIEW vw_UserActivity AS

SELECT

    u.user_id,

    u.username,

    COUNT(DISTINCT p.post_id)
    AS total_posts,

    COUNT(DISTINCT l.like_id)
    AS total_likes,

    COUNT(DISTINCT c.comment_id)
    AS total_comments

FROM Users u

LEFT JOIN Posts p
ON u.user_id = p.user_id

LEFT JOIN Likes l
ON p.post_id = l.post_id

LEFT JOIN Comments c
ON p.post_id = c.post_id

GROUP BY
    u.user_id,
    u.username;
DELIMITER $$

CREATE PROCEDURE GetUserActivity(

    IN p_user_id INT

)

BEGIN

    SELECT *

    FROM vw_UserActivity

    WHERE user_id = p_user_id;

END $$

DELIMITER ;
-- F09 - GỢI Ý KẾT BẠN
DELIMITER $$

CREATE PROCEDURE SuggestFriends(

    IN p_user_id INT

)

BEGIN

WITH FriendList AS(

    SELECT receiver_id AS friend_id

    FROM Friendships

    WHERE sender_id = p_user_id

    AND status = 'accepted'

    UNION

    SELECT sender_id AS friend_id

    FROM Friendships

    WHERE receiver_id = p_user_id

    AND status = 'accepted'

)

SELECT DISTINCT

    u.user_id,
    u.username

FROM Friendships f

JOIN Users u
ON u.user_id = f.receiver_id

WHERE f.sender_id IN(

    SELECT friend_id
    FROM FriendList

)

AND u.user_id != p_user_id;

END $$

DELIMITER ;
-- F10 - QUẢN LÝ XÓA BÀI VIẾT
DELIMITER $$

CREATE PROCEDURE DeletePost(

    IN p_post_id INT,
    IN p_user_id INT

)

BEGIN

    START TRANSACTION;

    IF EXISTS(

        SELECT 1

        FROM Posts

        WHERE post_id = p_post_id

        AND user_id = p_user_id

    ) THEN

        DELETE FROM Posts

        WHERE post_id = p_post_id;

        COMMIT;

    ELSE

        ROLLBACK;

    END IF;

END $$

DELIMITER ;
-- F11 - QUẢN LÝ XÓA TÀI KHOẢN
DELIMITER $$

CREATE PROCEDURE DeleteUser(

    IN p_user_id INT

)

BEGIN

    START TRANSACTION;

    IF EXISTS(

        SELECT 1

        FROM Users

        WHERE user_id = p_user_id

    ) THEN

        DELETE FROM Users

        WHERE user_id = p_user_id;

        COMMIT;

    ELSE

        ROLLBACK;

    END IF;

END $$

DELIMITER ;


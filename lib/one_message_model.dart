enum DeliveryStatus1 { sending, delivered, read }


class Message {
 final String sender;
 final String text;
 final bool isAI;
 final DateTime time;
 DeliveryStatus1 status;
 bool isFlagged;


 Message({
   required this.sender,
   required this.text,
   this.isAI = false,
   this.status = DeliveryStatus1.sending,
   this.isFlagged = false,
   DateTime? time,
 }) : time = time ?? DateTime.now();
}




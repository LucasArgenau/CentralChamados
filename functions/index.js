const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

// Função 1: Notificar SuporteTI quando um novo chamado é aberto
exports.notifySupportOnNewTicket = functions.firestore
  .document('tickets/{ticketId}')
  .onCreate(async (snap, context) => {
    const ticket = snap.data();
    const userId = ticket.userId; // O ID do funcionário que abriu o chamado

    // Buscar todos os SuporteTI
    const suporteTiSnapshot = await admin.firestore()
      .collection('users')
      .where('tipoUsuario', '==', 'SuporteTI')
      .get();

    // Criar a notificação para cada SuporteTI
    const notifications = suporteTiSnapshot.docs.map(async (doc) => {
      const user = doc.data();
      const notification = {
        userId: user.userId,
        title: 'Novo Chamado Aberto',
        message: `Chamado aberto por ${userId}. Descrição: ${ticket.descricaoProblema}`,
        status: 'pendente',
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        tipo: 'novo_chamado',
        action: { ticketId: context.params.ticketId },
        priority: 'alta'
      };

      // Salvar a notificação no Firestore
      await admin.firestore().collection('notifications').add(notification);

      // Enviar a notificação via FCM
      await admin.messaging().sendToDevice(user.fcmToken, {
        notification: {
          title: notification.title,
          body: notification.message
        },
        data: notification.action
      });
    });

    await Promise.all(notifications); // Envia as notificações para todos os SuporteTI
  });

// Função 2: Notificar o funcionário quando o status de um chamado for alterado
exports.notifyUserOnStatusChange = functions.firestore
  .document('tickets/{ticketId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();

    // Se o status não foi alterado, não envia notificação
    if (before.status === after.status) return null;

    const userId = after.userId; // O funcionário que tem o chamado

    // Obter o token do funcionário
    const userSnapshot = await admin.firestore().collection('users').doc(userId).get();
    const user = userSnapshot.data();

    const notification = {
      userId: userId,
      title: 'Status do Chamado Atualizado',
      message: `O status do seu chamado foi alterado para ${after.status}`,
      status: 'pendente',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      tipo: 'status_alterado',
      action: { ticketId: context.params.ticketId },
      priority: 'normal'
    };

    // Salvar a notificação no Firestore
    await admin.firestore().collection('notifications').add(notification);

    // Enviar a notificação via FCM para o funcionário
    await admin.messaging().sendToDevice(user.fcmToken, {
      notification: {
        title: notification.title,
        body: notification.message
      },
      data: notification.action
    });

    return null;
  });

// Função 3: Notificar o funcionário quando um comentário for adicionado
exports.notifyUserOnNewComment = functions.firestore
  .document('tickets/{ticketId}/comentarios/{commentId}')
  .onCreate(async (snap, context) => {
    const comment = snap.data();
    const ticketId = context.params.ticketId;

    // Obter o ticket para encontrar o funcionário que tem o chamado
    const ticketSnapshot = await admin.firestore().collection('tickets').doc(ticketId).get();
    const ticket = ticketSnapshot.data();
    const userId = ticket.userId;

    // Obter o token do funcionário
    const userSnapshot = await admin.firestore().collection('users').doc(userId).get();
    const user = userSnapshot.data();

    const notification = {
      userId: userId,
      title: 'Novo Comentário no Seu Chamado',
      message: `Comentário adicionado: ${comment.texto || 'Sem conteúdo'}`,
      status: 'pendente',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      tipo: 'comentario_adicionado',
      action: { ticketId: ticketId, commentId: context.params.commentId },
      priority: 'normal'
    };

    // Salvar a notificação no Firestore
    await admin.firestore().collection('notifications').add(notification);

    // Enviar a notificação via FCM para o funcionário
    await admin.messaging().sendToDevice(user.fcmToken, {
      notification: {
        title: notification.title,
        body: notification.message
      },
      data: notification.action
    });

    return null;
  });

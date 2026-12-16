'use strict';
(function () {
  const STRINGS = {
    en: {
      opening: 'Opening',
      gone: 'This link is no longer available.',
      goneDetail: 'It may have been withdrawn or replaced by a new one. Whoever sent it can tell you.',
      expired: 'This link has expired.',
      expiredDetail: 'Whoever sent it can make a new one.',
      incomplete: 'This link is incomplete. Check that you copied all of it.',
      network: 'The photos could not be loaded. Check your connection and try again.',
      retry: 'Try again',
      newer: 'This link was made with a newer version of this page and cannot be shown here.',
      failed: 'This browser could not start what the page needs. A current browser should manage it.',
      lockLead: 'This one has a password.',
      password: 'Password',
      open: 'Open',
      checking: 'One moment, this takes a few seconds.',
      wrong: 'That is not the password. Try again.',
      memory: 'This device ran out of memory on the password. Closing other tabs may help.',
      nothing: 'Nothing here right now.',
      downloadAll: 'Download all',
      download: 'Download',
      close: 'Close',
      previous: 'Previous',
      next: 'Next',
      photos: (n) => n === 1 ? '1 photo' : n + ' photos',
      videos: (n) => n === 1 ? '1 video' : n + ' videos',
      videoNote: 'Only a still of this video is shared here.',
      play: 'Play',
      loadingVideo: (p) => 'Loading the video, ' + p + ' %',
      cantPlay: 'This browser cannot play this video. Download it instead.',
      videoTooLarge: 'Too large to play in this browser. Download it instead.',
      preparing: (i, n, p) => 'Saving ' + i + ' of ' + n + ', ' + p + ' %',
      saving: (p) => 'Saving, ' + p + ' %',
      saved: 'Saved.',
      cancel: 'Cancel',
      saveFailed: 'That did not work out. Try again.',
      gaveUp: 'Left out, not available any more: ',
      tooLarge: 'Too large to save in this browser. Chrome or Edge on a computer can do it.',
      parts: (size, n) => 'That is ' + size + ', too much for one file in this browser. Here it is in ' + n + ' parts.',
      part: (i) => 'Part ' + i,
      noPicture: 'No preview of this one.',
      share: 'Share or save',
      getting: (p) => 'Getting it ready, ' + p + ' %',
      shareReady: 'Ready to share.',
      shareNow: 'Share',
      edited: 'Edited',
      original: 'Original',
      applying: 'Applying the edits',
      fullscreen: 'Full screen',
      exitFullscreen: 'Leave full screen',
      slideshow: 'Play slideshow',
      pauseSlideshow: 'Pause slideshow',
      until: (date) => 'Available until ' + date,
      select: 'Select',
      selected: (n) => n + ' selected',
      chooseSome: 'Pick the ones you want.',
      newItems: (n, videos) => n === 1
        ? (videos ? '1 new video' : '1 new photo')
        : n + (videos ? ' new videos' : ' new photos'),
      addPhotos: 'Add photos',
      addLead: 'You can add photos and videos of your own here.',
      addDetail: 'They are encrypted in this browser before they leave it, and only whoever shared this link can open them.',
      nextReview: 'That person looks at them first, then they show up here.',
      nextAuto: 'They join the album the next time that person has the app open.',
      yourName: 'Your name (optional)',
      chooseFiles: 'Choose photos and videos',
      dropHere: 'Drop photos and videos here, or',
      dropPage: 'Let go to add them',
      remove: 'Remove',
      sendFiles: (n) => n === 1 ? 'Send 1 file' : 'Send ' + n + ' files',
      queued: 'Up next',
      encrypting: (p) => 'Encrypting, ' + p + ' %',
      sending: (p) => 'Sending, ' + p + ' %',
      sent: 'Sent',
      cancelled: 'Cancelled',
      cancelAll: 'Cancel all',
      sentOf: (done, total, p) => done + ' of ' + total + ' sent, ' + p + ' %',
      uploadTooLarge: (limit) => 'Too large, the limit is ' + limit + '.',
      uploadFailed: 'That did not work out.',
      notMedia: 'Only photos and videos can be added here.',
      emptyFile: 'This file is empty.',
      doneReview: (n) => n === 1
        ? '1 sent. Whoever shared the link looks at it first, then it shows up here.'
        : n + ' sent. Whoever shared the link looks at them first, then they show up here.',
      doneAuto: (n) => n === 1
        ? '1 sent. It joins the album the next time whoever shared the link has the app open.'
        : n + ' sent. They join the album the next time whoever shared the link has the app open.',
      doneNone: 'Nothing was sent.',
      someFailed: (n) => n === 1 ? '1 did not go through. Try it again or leave it.' : n + ' did not go through. Try them again or leave them.',
      addMore: 'Add more',
      addLate: 'This link no longer takes new photos.',
      yours: 'Your photos',
      yoursNote: 'Only this browser keeps this list.',
      forget: 'Forget this list',
      approval: 'Waiting for approval',
      added: 'Added',
      soon: 'On its way',
      waitingLine: (n) => n === 1 ? '1 photo is waiting for approval' : n + ' photos are waiting for approval',
      details: 'Details',
      showDetails: 'Show details',
      hideDetails: 'Hide details',
      noDetails: 'Nothing more is known about this one.',
      qr: 'Open on your phone',
      qrLead: 'Point your phone’s camera at this code to open the link there.',
      qrPassword: 'It asks for the password there as well.',
      sections: 'Sections',
      scrubber: 'Jump to a date',
      photoFrom: (date) => 'Photo from ' + date,
      videoFrom: (date) => 'Video from ' + date,
      photo: 'Photo',
      video: 'Video',
    },
    de: {
      opening: 'Wird geöffnet',
      gone: 'Dieser Link ist nicht mehr verfügbar.',
      goneDetail: 'Vielleicht wurde er zurückgezogen oder durch einen neuen ersetzt. Das weiß die Person, die ihn dir geschickt hat.',
      expired: 'Dieser Link ist abgelaufen.',
      expiredDetail: 'Wer ihn dir geschickt hat, kann einen neuen machen.',
      incomplete: 'Dieser Link ist unvollständig. Schau mal, ob du ihn ganz kopiert hast.',
      network: 'Die Fotos lassen sich gerade nicht laden. Prüf deine Verbindung und versuch es noch mal.',
      retry: 'Noch mal versuchen',
      newer: 'Dieser Link stammt aus einer neueren Version dieser Seite und lässt sich hier nicht anzeigen.',
      failed: 'Dieser Browser konnte nicht starten, was die Seite braucht. Mit einem aktuellen Browser sollte es klappen.',
      lockLead: 'Hier braucht es ein Passwort.',
      password: 'Passwort',
      open: 'Öffnen',
      checking: 'Einen Moment, das dauert ein paar Sekunden.',
      wrong: 'Das ist nicht das Passwort. Versuch es noch mal.',
      memory: 'Für das Passwort reicht der Speicher auf diesem Gerät gerade nicht. Vielleicht hilft es, andere Tabs zu schließen.',
      nothing: 'Hier ist gerade nichts.',
      downloadAll: 'Alle herunterladen',
      download: 'Herunterladen',
      close: 'Schließen',
      previous: 'Zurück',
      next: 'Weiter',
      photos: (n) => n === 1 ? '1 Foto' : n + ' Fotos',
      videos: (n) => n === 1 ? '1 Video' : n + ' Videos',
      videoNote: 'Von diesem Video gibt es hier nur ein Standbild.',
      play: 'Abspielen',
      loadingVideo: (p) => 'Video wird geladen, ' + p + ' %',
      cantPlay: 'Dieser Browser kann das Video nicht abspielen. Lad es einfach herunter.',
      videoTooLarge: 'Zu groß zum Abspielen in diesem Browser. Lad es einfach herunter.',
      preparing: (i, n, p) => 'Speichere ' + i + ' von ' + n + ', ' + p + ' %',
      saving: (p) => 'Speichere, ' + p + ' %',
      saved: 'Gespeichert.',
      cancel: 'Abbrechen',
      saveFailed: 'Das hat nicht geklappt. Versuch es noch mal.',
      gaveUp: 'Nicht mehr verfügbar und deshalb nicht dabei: ',
      tooLarge: 'Zu groß zum Speichern in diesem Browser. Mit Chrome oder Edge am Computer geht es.',
      parts: (size, n) => 'Das sind ' + size + ', zu viel für eine Datei in diesem Browser. Hier ist es in ' + n + ' Teilen.',
      part: (i) => 'Teil ' + i,
      noPicture: 'Dazu gibt es keine Vorschau.',
      share: 'Teilen oder sichern',
      getting: (p) => 'Wird vorbereitet, ' + p + ' %',
      shareReady: 'Bereit zum Teilen.',
      shareNow: 'Teilen',
      edited: 'Bearbeitet',
      original: 'Original',
      applying: 'Änderungen werden übernommen',
      fullscreen: 'Vollbild',
      exitFullscreen: 'Vollbild beenden',
      slideshow: 'Diashow starten',
      pauseSlideshow: 'Diashow anhalten',
      until: (date) => 'Verfügbar bis zum ' + date,
      select: 'Auswählen',
      selected: (n) => n + ' ausgewählt',
      chooseSome: 'Such dir aus, was du haben willst.',
      newItems: (n, videos) => n === 1
        ? (videos ? '1 neues Video' : '1 neues Foto')
        : n + (videos ? ' neue Videos' : ' neue Fotos'),
      addPhotos: 'Fotos hinzufügen',
      addLead: 'Hier kannst du eigene Fotos und Videos dazulegen.',
      addDetail: 'Sie werden schon in diesem Browser verschlüsselt, bevor sie ihn verlassen, und öffnen kann sie nur, wer diesen Link geteilt hat.',
      nextReview: 'Die Person schaut sie sich erst mal an, dann tauchen sie hier auf.',
      nextAuto: 'Sie kommen ins Album, sobald die Person das nächste Mal die App offen hat.',
      yourName: 'Dein Name (freiwillig)',
      chooseFiles: 'Fotos und Videos auswählen',
      dropHere: 'Zieh deine Fotos und Videos einfach hierher, oder',
      dropPage: 'Loslassen, dann kommen sie dazu',
      remove: 'Entfernen',
      sendFiles: (n) => n === 1 ? '1 Datei senden' : n + ' Dateien senden',
      queued: 'Kommt gleich dran',
      encrypting: (p) => 'Wird verschlüsselt, ' + p + ' %',
      sending: (p) => 'Wird gesendet, ' + p + ' %',
      sent: 'Gesendet',
      cancelled: 'Abgebrochen',
      cancelAll: 'Alle abbrechen',
      sentOf: (done, total, p) => done + ' von ' + total + ' gesendet, ' + p + ' %',
      uploadTooLarge: (limit) => 'Zu groß, mehr als ' + limit + ' geht nicht.',
      uploadFailed: 'Das hat nicht geklappt.',
      notMedia: 'Hier gehen nur Fotos und Videos.',
      emptyFile: 'Die Datei ist leer.',
      doneReview: (n) => n === 1
        ? 'Eins gesendet. Wer den Link geteilt hat, schaut es sich erst mal an, dann taucht es hier auf.'
        : n + ' gesendet. Wer den Link geteilt hat, schaut sie sich erst mal an, dann tauchen sie hier auf.',
      doneAuto: (n) => n === 1
        ? 'Eins gesendet. Es kommt ins Album, sobald die Person, die den Link geteilt hat, das nächste Mal die App offen hat.'
        : n + ' gesendet. Sie kommen ins Album, sobald die Person, die den Link geteilt hat, das nächste Mal die App offen hat.',
      doneNone: 'Es wurde nichts gesendet.',
      someFailed: (n) => n === 1 ? 'Eins ist nicht durchgegangen. Versuch es ruhig noch mal.' : n + ' sind nicht durchgegangen. Versuch sie ruhig noch mal.',
      addMore: 'Mehr hinzufügen',
      addLate: 'Über diesen Link lässt sich gerade nichts mehr hinzufügen.',
      yours: 'Deine Fotos',
      yoursNote: 'Die Liste gibt es nur hier in diesem Browser.',
      forget: 'Liste vergessen',
      approval: 'Wartet auf Freigabe',
      added: 'Hinzugefügt',
      soon: 'Kommt gleich dazu',
      waitingLine: (n) => n === 1 ? '1 Foto wartet auf Freigabe' : n + ' Fotos warten auf Freigabe',
      details: 'Details',
      showDetails: 'Details zeigen',
      hideDetails: 'Details ausblenden',
      noDetails: 'Mehr ist dazu nicht bekannt.',
      qr: 'Auf dem Handy öffnen',
      qrLead: 'Halt die Kamera deines Handys auf den Code, dann geht der Link dort auf.',
      qrPassword: 'Das Passwort braucht es dort auch.',
      sections: 'Abschnitte',
      scrubber: 'Zu einem Datum springen',
      photoFrom: (date) => 'Foto vom ' + date,
      videoFrom: (date) => 'Video vom ' + date,
      photo: 'Foto',
      video: 'Video',
    },
    fr: {
      opening: 'Ouverture',
      gone: 'Ce lien n’est plus disponible.',
      goneDetail: 'Il a peut-être été retiré ou remplacé par un nouveau. La personne qui vous l’a envoyé pourra vous le dire.',
      expired: 'Ce lien a expiré.',
      expiredDetail: 'La personne qui vous l’a envoyé peut en créer un nouveau.',
      incomplete: 'Ce lien est incomplet. Vérifiez que vous l’avez copié en entier.',
      network: 'Impossible de charger les photos. Vérifiez votre connexion et réessayez.',
      retry: 'Réessayer',
      newer: 'Ce lien a été créé avec une version plus récente de cette page et ne peut pas s’afficher ici.',
      failed: 'Ce navigateur n’a pas pu lancer ce dont la page a besoin. Un navigateur à jour devrait y arriver.',
      lockLead: 'Celui-ci est protégé par un mot de passe.',
      password: 'Mot de passe',
      open: 'Ouvrir',
      checking: 'Un instant, cela prend quelques secondes.',
      wrong: 'Ce n’est pas le bon mot de passe. Réessayez.',
      memory: 'Cet appareil manque de mémoire pour le mot de passe. Fermer d’autres onglets peut aider.',
      nothing: 'Rien ici pour le moment.',
      downloadAll: 'Tout télécharger',
      download: 'Télécharger',
      close: 'Fermer',
      previous: 'Précédent',
      next: 'Suivant',
      photos: (n) => n === 1 ? '1 photo' : n + ' photos',
      videos: (n) => n === 1 ? '1 vidéo' : n + ' vidéos',
      videoNote: 'Seule une image fixe de cette vidéo est partagée ici.',
      play: 'Lire',
      loadingVideo: (p) => 'Chargement de la vidéo, ' + p + ' %',
      cantPlay: 'Ce navigateur ne sait pas lire cette vidéo. Téléchargez-la plutôt.',
      videoTooLarge: 'Trop lourde pour être lue dans ce navigateur. Téléchargez-la plutôt.',
      preparing: (i, n, p) => 'Enregistrement de ' + i + ' sur ' + n + ', ' + p + ' %',
      saving: (p) => 'Enregistrement, ' + p + ' %',
      saved: 'Enregistré.',
      cancel: 'Annuler',
      saveFailed: 'Ça n’a pas marché. Réessayez.',
      gaveUp: 'Laissés de côté, plus disponibles : ',
      tooLarge: 'Trop lourd pour être enregistré dans ce navigateur. Chrome ou Edge sur un ordinateur y arrivent.',
      parts: (size, n) => 'Cela fait ' + size + ', trop pour un seul fichier dans ce navigateur. Le voici en ' + n + ' parties.',
      part: (i) => 'Partie ' + i,
      noPicture: 'Pas d’aperçu pour celle-ci.',
      share: 'Partager ou enregistrer',
      getting: (p) => 'Préparation, ' + p + ' %',
      shareReady: 'Prêt à partager.',
      shareNow: 'Partager',
      edited: 'Retouchée',
      original: 'Originale',
      applying: 'Application des retouches',
      fullscreen: 'Plein écran',
      exitFullscreen: 'Quitter le plein écran',
      slideshow: 'Lancer le diaporama',
      pauseSlideshow: 'Mettre le diaporama en pause',
      until: (date) => 'Disponible jusqu’au ' + date,
      select: 'Sélectionner',
      selected: (n) => n === 1 ? '1 sélectionnée' : n + ' sélectionnées',
      chooseSome: 'Choisissez celles que vous voulez.',
      newItems: (n, videos) => n === 1
        ? (videos ? '1 nouvelle vidéo' : '1 nouvelle photo')
        : n + (videos ? ' nouvelles vidéos' : ' nouvelles photos'),
      addPhotos: 'Ajouter des photos',
      addLead: 'Vous pouvez ajouter ici vos propres photos et vidéos.',
      addDetail: 'Elles sont chiffrées dans ce navigateur avant d’en sortir, et seule la personne qui a partagé ce lien peut les ouvrir.',
      nextReview: 'Cette personne les regarde d’abord, puis elles apparaissent ici.',
      nextAuto: 'Elles rejoignent l’album la prochaine fois que cette personne ouvre l’app.',
      yourName: 'Votre nom (facultatif)',
      chooseFiles: 'Choisir des photos et des vidéos',
      dropHere: 'Déposez vos photos et vidéos ici, ou',
      dropPage: 'Relâchez pour les ajouter',
      remove: 'Retirer',
      sendFiles: (n) => n === 1 ? 'Envoyer 1 fichier' : 'Envoyer ' + n + ' fichiers',
      queued: 'Bientôt envoyé',
      encrypting: (p) => 'Chiffrement, ' + p + ' %',
      sending: (p) => 'Envoi, ' + p + ' %',
      sent: 'Envoyé',
      cancelled: 'Annulé',
      cancelAll: 'Tout annuler',
      sentOf: (done, total, p) => done + ' sur ' + total + ' envoyés, ' + p + ' %',
      uploadTooLarge: (limit) => 'Trop lourd, la limite est de ' + limit + '.',
      uploadFailed: 'Ça n’a pas marché.',
      notMedia: 'Seules les photos et les vidéos peuvent être ajoutées ici.',
      emptyFile: 'Ce fichier est vide.',
      doneReview: (n) => n === 1
        ? '1 envoyé. La personne qui a partagé le lien le regarde d’abord, puis il apparaît ici.'
        : n + ' envoyés. La personne qui a partagé le lien les regarde d’abord, puis ils apparaissent ici.',
      doneAuto: (n) => n === 1
        ? '1 envoyé. Il rejoint l’album la prochaine fois que la personne qui a partagé le lien ouvre l’app.'
        : n + ' envoyés. Ils rejoignent l’album la prochaine fois que la personne qui a partagé le lien ouvre l’app.',
      doneNone: 'Rien n’a été envoyé.',
      someFailed: (n) => n === 1 ? '1 n’est pas passé. Réessayez ou laissez tomber.' : n + ' ne sont pas passés. Réessayez ou laissez tomber.',
      addMore: 'En ajouter d’autres',
      addLate: 'Ce lien n’accepte plus de nouvelles photos.',
      yours: 'Vos photos',
      yoursNote: 'Cette liste n’existe que dans ce navigateur.',
      forget: 'Oublier cette liste',
      approval: 'En attente de validation',
      added: 'Dans l’album',
      soon: 'Bientôt dans l’album',
      waitingLine: (n) => n === 1 ? '1 photo attend d’être validée' : n + ' photos attendent d’être validées',
      details: 'Détails',
      showDetails: 'Afficher les détails',
      hideDetails: 'Masquer les détails',
      noDetails: 'On n’en sait pas plus sur celle-ci.',
      qr: 'Ouvrir sur votre téléphone',
      qrLead: 'Visez ce code avec l’appareil photo de votre téléphone pour y ouvrir le lien.',
      qrPassword: 'Le mot de passe vous y sera demandé aussi.',
      sections: 'Sections',
      scrubber: 'Aller à une date',
      photoFrom: (date) => 'Photo du ' + date,
      videoFrom: (date) => 'Vidéo du ' + date,
      photo: 'Photo',
      video: 'Vidéo',
    },
    es: {
      opening: 'Abriendo',
      gone: 'Este enlace ya no está disponible.',
      goneDetail: 'Puede que lo hayan retirado o cambiado por uno nuevo. Quien te lo envió te lo puede decir.',
      expired: 'Este enlace ha caducado.',
      expiredDetail: 'Quien te lo envió puede crear uno nuevo.',
      incomplete: 'Este enlace está incompleto. Comprueba que lo copiaste entero.',
      network: 'No se han podido cargar las fotos. Comprueba tu conexión y vuelve a intentarlo.',
      retry: 'Volver a intentarlo',
      newer: 'Este enlace se creó con una versión más reciente de esta página y aquí no se puede mostrar.',
      failed: 'Este navegador no ha podido arrancar lo que necesita la página. Con un navegador actualizado debería ir.',
      lockLead: 'Este tiene contraseña.',
      password: 'Contraseña',
      open: 'Abrir',
      checking: 'Un momento, esto tarda unos segundos.',
      wrong: 'Esa no es la contraseña. Inténtalo otra vez.',
      memory: 'Este dispositivo se ha quedado sin memoria con la contraseña. Cerrar otras pestañas puede ayudar.',
      nothing: 'Aquí no hay nada por ahora.',
      downloadAll: 'Descargar todo',
      download: 'Descargar',
      close: 'Cerrar',
      previous: 'Anterior',
      next: 'Siguiente',
      photos: (n) => n === 1 ? '1 foto' : n + ' fotos',
      videos: (n) => n === 1 ? '1 vídeo' : n + ' vídeos',
      videoNote: 'De este vídeo solo se comparte aquí una imagen fija.',
      play: 'Reproducir',
      loadingVideo: (p) => 'Cargando el vídeo, ' + p + ' %',
      cantPlay: 'Este navegador no puede reproducir este vídeo. Mejor descárgalo.',
      videoTooLarge: 'Es demasiado grande para reproducirlo en este navegador. Mejor descárgalo.',
      preparing: (i, n, p) => 'Guardando ' + i + ' de ' + n + ', ' + p + ' %',
      saving: (p) => 'Guardando, ' + p + ' %',
      saved: 'Guardado.',
      cancel: 'Cancelar',
      saveFailed: 'No ha funcionado. Inténtalo otra vez.',
      gaveUp: 'Se han quedado fuera porque ya no están disponibles: ',
      tooLarge: 'Es demasiado grande para guardarlo en este navegador. Chrome o Edge en un ordenador sí pueden.',
      parts: (size, n) => 'Son ' + size + ', demasiado para un solo archivo en este navegador. Aquí lo tienes en ' + n + ' partes.',
      part: (i) => 'Parte ' + i,
      noPicture: 'De esta no hay vista previa.',
      share: 'Compartir o guardar',
      getting: (p) => 'Preparándolo, ' + p + ' %',
      shareReady: 'Listo para compartir.',
      shareNow: 'Compartir',
      edited: 'Editada',
      original: 'Original',
      applying: 'Aplicando la edición',
      fullscreen: 'Pantalla completa',
      exitFullscreen: 'Salir de pantalla completa',
      slideshow: 'Ver como presentación',
      pauseSlideshow: 'Pausar la presentación',
      until: (date) => 'Disponible hasta el ' + date,
      select: 'Seleccionar',
      selected: (n) => n === 1 ? '1 seleccionado' : n + ' seleccionados',
      chooseSome: 'Elige los que quieras.',
      newItems: (n, videos) => n === 1
        ? (videos ? '1 vídeo nuevo' : '1 foto nueva')
        : n + (videos ? ' vídeos nuevos' : ' fotos nuevas'),
      addPhotos: 'Añadir fotos',
      addLead: 'Aquí puedes añadir tus propias fotos y vídeos.',
      addDetail: 'Se cifran en este navegador antes de salir de él, y solo quien compartió este enlace puede abrirlos.',
      nextReview: 'Esa persona los mira primero y luego aparecen aquí.',
      nextAuto: 'Entran en el álbum la próxima vez que esa persona abra la app.',
      yourName: 'Tu nombre (opcional)',
      chooseFiles: 'Elegir fotos y vídeos',
      dropHere: 'Suelta aquí tus fotos y vídeos, o',
      dropPage: 'Suelta para añadirlos',
      remove: 'Quitar',
      sendFiles: (n) => n === 1 ? 'Enviar 1 archivo' : 'Enviar ' + n + ' archivos',
      queued: 'En cola',
      encrypting: (p) => 'Cifrando, ' + p + ' %',
      sending: (p) => 'Enviando, ' + p + ' %',
      sent: 'Enviado',
      cancelled: 'Cancelado',
      cancelAll: 'Cancelar todo',
      sentOf: (done, total, p) => done + ' de ' + total + ' enviados, ' + p + ' %',
      uploadTooLarge: (limit) => 'Demasiado grande, el límite es ' + limit + '.',
      uploadFailed: 'No ha funcionado.',
      notMedia: 'Aquí solo se pueden añadir fotos y vídeos.',
      emptyFile: 'Este archivo está vacío.',
      doneReview: (n) => n === 1
        ? '1 enviado. Quien compartió el enlace lo mira primero y luego aparece aquí.'
        : n + ' enviados. Quien compartió el enlace los mira primero y luego aparecen aquí.',
      doneAuto: (n) => n === 1
        ? '1 enviado. Entra en el álbum la próxima vez que quien compartió el enlace abra la app.'
        : n + ' enviados. Entran en el álbum la próxima vez que quien compartió el enlace abra la app.',
      doneNone: 'No se ha enviado nada.',
      someFailed: (n) => n === 1 ? '1 no ha llegado. Vuelve a intentarlo o déjalo.' : n + ' no han llegado. Vuelve a intentarlo o déjalos.',
      addMore: 'Añadir más',
      addLate: 'Este enlace ya no admite fotos nuevas.',
      yours: 'Tus fotos',
      yoursNote: 'Esta lista solo está en este navegador.',
      forget: 'Olvidar esta lista',
      approval: 'Pendiente de aprobación',
      added: 'En el álbum',
      soon: 'Pronto en el álbum',
      waitingLine: (n) => n === 1 ? '1 foto está pendiente de aprobación' : n + ' fotos están pendientes de aprobación',
      details: 'Detalles',
      showDetails: 'Ver detalles',
      hideDetails: 'Ocultar detalles',
      noDetails: 'No se sabe nada más de esta.',
      qr: 'Abrir en el móvil',
      qrLead: 'Apunta la cámara del móvil a este código para abrir el enlace allí.',
      qrPassword: 'Allí también te pedirá la contraseña.',
      sections: 'Secciones',
      scrubber: 'Ir a una fecha',
      photoFrom: (date) => 'Foto del ' + date,
      videoFrom: (date) => 'Vídeo del ' + date,
      photo: 'Foto',
      video: 'Vídeo',
    },
    it: {
      opening: 'Apertura in corso',
      gone: 'Questo link non è più disponibile.',
      goneDetail: 'Forse è stato ritirato o sostituito da uno nuovo. Chi te l’ha mandato può dirtelo.',
      expired: 'Questo link è scaduto.',
      expiredDetail: 'Chi te l’ha mandato può crearne uno nuovo.',
      incomplete: 'Questo link è incompleto. Controlla di averlo copiato tutto.',
      network: 'Non è stato possibile caricare le foto. Controlla la connessione e riprova.',
      retry: 'Riprova',
      newer: 'Questo link è stato creato con una versione più recente di questa pagina e qui non si può mostrare.',
      failed: 'Questo browser non è riuscito ad avviare quello che serve alla pagina. Con un browser aggiornato dovrebbe funzionare.',
      lockLead: 'Questo è protetto da una password.',
      password: 'Password',
      open: 'Apri',
      checking: 'Un attimo, ci vuole qualche secondo.',
      wrong: 'Non è la password giusta. Riprova.',
      memory: 'Su questo dispositivo la memoria non basta per la password. Chiudere altre schede può aiutare.',
      nothing: 'Qui per ora non c’è niente.',
      downloadAll: 'Scarica tutto',
      download: 'Scarica',
      close: 'Chiudi',
      previous: 'Precedente',
      next: 'Successivo',
      photos: (n) => n === 1 ? '1 foto' : n + ' foto',
      videos: (n) => n === 1 ? '1 video' : n + ' video',
      videoNote: 'Di questo video qui c’è solo un fotogramma.',
      play: 'Riproduci',
      loadingVideo: (p) => 'Caricamento del video, ' + p + ' %',
      cantPlay: 'Questo browser non riesce a riprodurre il video. Meglio scaricarlo.',
      videoTooLarge: 'Troppo grande da riprodurre in questo browser. Meglio scaricarlo.',
      preparing: (i, n, p) => 'Salvataggio ' + i + ' di ' + n + ', ' + p + ' %',
      saving: (p) => 'Salvataggio, ' + p + ' %',
      saved: 'Salvato.',
      cancel: 'Annulla',
      saveFailed: 'Non ha funzionato. Riprova.',
      gaveUp: 'Lasciati fuori perché non più disponibili: ',
      tooLarge: 'Troppo grande da salvare in questo browser. Chrome o Edge su un computer ci riescono.',
      parts: (size, n) => 'Sono ' + size + ', troppo per un solo file in questo browser. Eccolo in ' + n + ' parti.',
      part: (i) => 'Parte ' + i,
      noPicture: 'Per questa non c’è un’anteprima.',
      share: 'Condividi o salva',
      getting: (p) => 'Preparazione, ' + p + ' %',
      shareReady: 'Pronto da condividere.',
      shareNow: 'Condividi',
      edited: 'Modificata',
      original: 'Originale',
      applying: 'Applicazione delle modifiche',
      fullscreen: 'Schermo intero',
      exitFullscreen: 'Esci dallo schermo intero',
      slideshow: 'Avvia la presentazione',
      pauseSlideshow: 'Metti in pausa la presentazione',
      until: (date) => 'Disponibile fino al ' + date,
      select: 'Seleziona',
      selected: (n) => n === 1 ? '1 selezionato' : n + ' selezionati',
      chooseSome: 'Scegli quelli che vuoi.',
      newItems: (n, videos) => n === 1
        ? (videos ? '1 video nuovo' : '1 foto nuova')
        : n + (videos ? ' video nuovi' : ' foto nuove'),
      addPhotos: 'Aggiungi foto',
      addLead: 'Qui puoi aggiungere foto e video tuoi.',
      addDetail: 'Vengono cifrati in questo browser prima di uscirne, e solo chi ha condiviso questo link può aprirli.',
      nextReview: 'Quella persona li guarda prima, poi compaiono qui.',
      nextAuto: 'Entrano nell’album la prossima volta che quella persona apre l’app.',
      yourName: 'Il tuo nome (facoltativo)',
      chooseFiles: 'Scegli foto e video',
      dropHere: 'Trascina qui le tue foto e i tuoi video, oppure',
      dropPage: 'Rilascia per aggiungerli',
      remove: 'Togli',
      sendFiles: (n) => n === 1 ? 'Invia 1 file' : 'Invia ' + n + ' file',
      queued: 'In coda',
      encrypting: (p) => 'Cifratura, ' + p + ' %',
      sending: (p) => 'Invio, ' + p + ' %',
      sent: 'Inviato',
      cancelled: 'Annullato',
      cancelAll: 'Annulla tutto',
      sentOf: (done, total, p) => done + ' di ' + total + ' inviati, ' + p + ' %',
      uploadTooLarge: (limit) => 'Troppo grande, il limite è ' + limit + '.',
      uploadFailed: 'Non ha funzionato.',
      notMedia: 'Qui si possono aggiungere solo foto e video.',
      emptyFile: 'Questo file è vuoto.',
      doneReview: (n) => n === 1
        ? '1 inviato. Chi ha condiviso il link lo guarda prima, poi compare qui.'
        : n + ' inviati. Chi ha condiviso il link li guarda prima, poi compaiono qui.',
      doneAuto: (n) => n === 1
        ? '1 inviato. Entra nell’album la prossima volta che chi ha condiviso il link apre l’app.'
        : n + ' inviati. Entrano nell’album la prossima volta che chi ha condiviso il link apre l’app.',
      doneNone: 'Non è stato inviato niente.',
      someFailed: (n) => n === 1 ? '1 non è passato. Riprova o lascia perdere.' : n + ' non sono passati. Riprova o lascia perdere.',
      addMore: 'Aggiungine altri',
      addLate: 'Questo link non accetta più foto nuove.',
      yours: 'Le tue foto',
      yoursNote: 'Questo elenco esiste solo in questo browser.',
      forget: 'Dimentica questo elenco',
      approval: 'In attesa di approvazione',
      added: 'Nell’album',
      soon: 'Presto nell’album',
      waitingLine: (n) => n === 1 ? '1 foto è in attesa di approvazione' : n + ' foto sono in attesa di approvazione',
      details: 'Dettagli',
      showDetails: 'Mostra dettagli',
      hideDetails: 'Nascondi dettagli',
      noDetails: 'Di questa non si sa altro.',
      qr: 'Apri sul telefono',
      qrLead: 'Inquadra questo codice con la fotocamera del telefono per aprire lì il link.',
      qrPassword: 'Anche lì ti chiederà la password.',
      sections: 'Sezioni',
      scrubber: 'Vai a una data',
      photoFrom: (date) => 'Foto del ' + date,
      videoFrom: (date) => 'Video del ' + date,
      photo: 'Foto',
      video: 'Video',
    },
  };

  // The first of the visitor's languages this page speaks, and the tag it came
  // with, so dates read the way they do where the visitor is.
  function pickLanguage() {
    const wanted = navigator.languages && navigator.languages.length
      ? navigator.languages
      : [navigator.language || 'en'];
    for (const tag of wanted) {
      const code = String(tag || '').toLowerCase().slice(0, 2);
      if (!STRINGS[code]) continue;
      try {
        return { lang: code, locale: Intl.getCanonicalLocales(tag)[0] || code };
      } catch (_) {
        return { lang: code, locale: code };
      }
    }
    return { lang: 'en', locale: 'en' };
  }
  const { lang, locale } = pickLanguage();
  const t = STRINGS[lang];
  document.documentElement.lang = lang;

  // Filled in by tool/link_viewer/build.dart: the version of this page, which its
  // service worker, viewer-sw.js next to it, answers a ping with. A worker of an
  // older page still running says another number and is not used.
  const SW_VERSION = '{{SW_VERSION}}';

  // What one browser tab holds in memory for a file or zip. Past this a computer
  // with Chrome or Edge writes straight to disk and everyone else gets parts.
  const touch = navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches;
  const fineHover = matchMedia('(hover: hover) and (pointer: fine)').matches;
  const BLOB_LIMIT = touch ? 512 * 1024 * 1024 : 2 * 1024 * 1024 * 1024;
  const SHARE_LIMIT = 50 * 1024 * 1024;
  // The largest original the page decodes into a picture, to zoom past the
  // preview or to draw an edited copy from.
  const ORIGINAL_DRAW_LIMIT = 50 * 1024 * 1024;
  // An edited copy is drawn from at most this many pixels, 48 MP on a computer:
  // a phone's browser refuses a larger canvas, and the tone holds several
  // copies of them.
  const EDITED_AREA = touch ? 4096 * 4096 : 8192 * 6144;
  const EDITED_QUALITY = 0.92;
  const THUMBS_KEPT = 2000;
  const LARGE_KEPT = 12;
  const ORIGINALS_KEPT = 3;
  const THUMB_FETCHES = 6;
  const POLL_MS = 3 * 60 * 1000;
  const SLIDE_MS = 4000;
  const LONG_LINK = 300;
  const MAX_ZOOM = 8;
  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
  const still = () => reducedMotion.matches;

  const root = document.getElementById('root');
  const statusBar = document.getElementById('status');
  let linkId = '';

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined && text !== null) node.textContent = text;
    return node;
  }

  function icon(name) {
    const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    svg.setAttribute('aria-hidden', 'true');
    const use = document.createElementNS('http://www.w3.org/2000/svg', 'use');
    use.setAttribute('href', '#i-' + name);
    svg.append(use);
    return svg;
  }

  function setIcon(button, name, label) {
    button.replaceChildren(icon(name));
    button.setAttribute('aria-label', label);
    button.title = label;
  }

  function iconButton(name, label, onClick, extra) {
    const b = el('button', 'lb-icon' + (extra ? ' ' + extra : ''));
    b.type = 'button';
    setIcon(b, name, label);
    b.addEventListener('click', onClick);
    return b;
  }

  // The next or previous of [list] from where the focus is, round at the ends.
  function cycle(list, back) {
    const at = list.indexOf(document.activeElement);
    const to = at < 0 ? (back ? list.length - 1 : 0) : (at + (back ? -1 : 1) + list.length) % list.length;
    list[to].focus();
  }

  function button(className, label, onClick) {
    const b = el('button', className, label);
    b.type = 'button';
    if (onClick) b.addEventListener('click', onClick);
    return b;
  }

  // Runs [done] once [node] has moved to [styles] over [ms], or at once when
  // the visitor asked for less motion.
  function glide(node, styles, ms, done, easing) {
    if (still() || ms <= 0) {
      node.style.transition = 'none';
      Object.assign(node.style, styles);
      if (done) done();
      return;
    }
    node.style.transition = Object.keys(styles)
      .map((name) => name.replace(/[A-Z]/g, (c) => '-' + c.toLowerCase()) + ' ' + ms + 'ms ' + (easing || 'cubic-bezier(.2,.7,.2,1)'))
      .join(', ');
    void node.offsetWidth;
    Object.assign(node.style, styles);
    if (done) setTimeout(done, ms + 20);
  }

  // ---- talking to the part that holds the keys

  function startCore() {
    const source = document.getElementById('core').textContent;
    const pending = new Map();
    const progressOf = new Map();
    const streamHandlers = new Map();
    let nextId = 1;
    let post = null;
    let resolveReady;
    let rejectReady;
    const ready = new Promise((resolve, reject) => {
      resolveReady = resolve;
      rejectReady = reject;
    });

    function incoming(message) {
      if (message.ready) return resolveReady();
      if (message.failed) return rejectReady(new Error('core'));
      if (message.progressOf !== undefined) {
        const onProgress = progressOf.get(message.progressOf);
        if (onProgress) onProgress(message);
        return;
      }
      if (message.reply !== undefined) {
        const resolve = pending.get(message.reply);
        pending.delete(message.reply);
        progressOf.delete(message.reply);
        if (resolve) resolve(message);
        return;
      }
      if (message.stream !== undefined) {
        const handler = streamHandlers.get(message.stream);
        if (handler) handler(message);
      }
    }

    function onPage() {
      window.__coreOut = incoming;
      const script = document.createElement('script');
      script.textContent = source;
      document.head.append(script);
      post = (message) => window.__coreIn(message);
    }

    let worker = null;
    let settled = false;
    const fallBack = () => {
      if (settled) return;
      settled = true;
      if (worker) worker.terminate();
      try {
        onPage();
      } catch (error) {
        rejectReady(error);
      }
    };
    try {
      const url = URL.createObjectURL(new Blob([source], { type: 'text/javascript' }));
      worker = new Worker(url);
      worker.onerror = fallBack;
      worker.onmessage = (event) => {
        if (event.data.ready || event.data.failed) settled = true;
        if (event.data.failed) return fallBack();
        incoming(event.data);
      };
      post = (message, transfer) => worker.postMessage(message, transfer || []);
      setTimeout(fallBack, 15000);
    } catch (_) {
      fallBack();
    }

    return {
      ready,
      call(op, fields, onProgress) {
        const id = nextId++;
        return new Promise((resolve) => {
          pending.set(id, resolve);
          if (onProgress) progressOf.set(id, onProgress);
          post(Object.assign({ op, id }, fields));
        });
      },
      // Yields plaintext chunk by chunk. The worker sends the next one when this
      // one has been taken, so a slow disk holds up the network and not memory.
      async *stream(i, control) {
        const sid = nextId++;
        const queue = [];
        let wake = null;
        streamHandlers.set(sid, (message) => {
          queue.push(message);
          if (wake) {
            wake();
            wake = null;
          }
        });
        if (control) control.cancel = () => post({ cancel: sid });
        post({ op: 'stream', sid, i });
        try {
          for (;;) {
            if (queue.length === 0) await new Promise((resolve) => { wake = resolve; });
            const message = queue.shift();
            if (message.error) throw new Error(message.error);
            if (message.done || message.cancelled) return;
            yield message.chunk;
            post({ ack: sid });
          }
        } finally {
          streamHandlers.delete(sid);
        }
      },
    };
  }

  // ---- screens

  function notice(lead, detail, action) {
    root.replaceChildren();
    const box = el('div', 'notice');
    box.append(el('p', 'lead', lead));
    if (detail) box.append(el('p', null, detail));
    if (action) box.append(button('btn', action.label, action.run));
    root.append(box);
  }

  function parseFragment() {
    const parts = location.hash.slice(1).split('.');
    if (!/^[0-9a-f]{32}$/.test(parts[0] || '')) return null;
    if (parts.length === 2 && /^[A-Za-z0-9_-]{43}$/.test(parts[1])) {
      return { linkId: parts[0], key: parts[1] };
    }
    if (parts.length === 3 && parts[1] === 'p' && /^[A-Za-z0-9_-]{22}$/.test(parts[2])) {
      return { linkId: parts[0], salt: parts[2] };
    }
    return null;
  }

  // Storage can be switched off, full, or throw in a private window. Without it
  // the page asks for the password again on a reload, as it always did.
  const store = {
    get(area, key) {
      try {
        return window[area].getItem(key);
      } catch (_) {
        return null;
      }
    },
    set(area, key, value) {
      try {
        if (value === null) window[area].removeItem(key);
        else window[area].setItem(key, value);
      } catch (_) {
        // Nothing to keep it in.
      }
    },
  };
  const rememberKey = (id) => 'obscura.link.' + id;

  function askPassword(core) {
    return new Promise((resolve) => {
      root.replaceChildren();
      const box = el('div', 'notice');
      box.append(el('p', 'lead', t.lockLead));
      const form = el('form', 'lock');
      form.autocomplete = 'off';
      const input = el('input');
      input.type = 'password';
      input.setAttribute('aria-label', t.password);
      input.placeholder = t.password;
      input.autocomplete = 'off';
      input.spellcheck = false;
      const line = el('p', 'wrong');
      line.setAttribute('role', 'status');
      const submit = el('button', 'btn primary', t.open);
      submit.type = 'submit';
      form.append(input, line, submit);
      box.append(form);
      root.append(box);
      input.focus();
      form.addEventListener('submit', async (event) => {
        event.preventDefault();
        if (!input.value) return;
        submit.disabled = true;
        input.disabled = true;
        line.textContent = t.checking;
        line.style.color = 'var(--muted)';
        const result = await core.call('unlock', { password: input.value });
        if (result.status === 'ok') return resolve(result.remember || null);
        line.style.color = '';
        line.textContent = result.status === 'memory' ? t.memory : t.wrong;
        submit.disabled = false;
        input.disabled = false;
        input.value = '';
        input.focus();
      });
    });
  }

  async function load(core) {
    root.replaceChildren();
    const fragment = parseFragment();
    if (!fragment) return notice(t.incomplete);
    linkId = fragment.linkId;
    const base = new URL('.', location.href).href;
    await core.call('init', { base, linkId: fragment.linkId, key: fragment.key, salt: fragment.salt });
    const retry = { label: t.retry, run: () => load(core) };
    let opened = null;
    if (fragment.salt) {
      const lock = await core.call('fetchLock');
      if (lock.status === 'gone') {
        forgetSent(linkId);
        return notice(t.gone, t.goneDetail);
      }
      if (lock.status !== 'ok') return notice(t.network, null, retry);
      // A password given earlier in this tab opens it again without asking. A
      // key that no longer opens the manifest is forgotten and the page asks.
      const token = store.get('sessionStorage', rememberKey(linkId));
      if (token && (await core.call('remembered', { token })).status === 'ok') {
        opened = await core.call('openManifest');
        if (opened.status === 'gone') {
          store.set('sessionStorage', rememberKey(linkId), null);
          opened = null;
        }
      }
      if (!opened) {
        const remember = await askPassword(core);
        if (remember) store.set('sessionStorage', rememberKey(linkId), remember);
        opened = await core.call('openManifest');
      }
    } else {
      opened = await core.call('openManifest');
    }
    if (opened.status === 'gone' || opened.status === 'expired') forgetSent(linkId);
    switch (opened.status) {
      case 'ok': return albumView(core, opened.manifest);
      case 'gone': return notice(t.gone, t.goneDetail);
      case 'expired': return notice(t.expired, t.expiredDetail);
      case 'newer': return notice(t.newer);
      default: return notice(t.network, null, retry);
    }
  }

  // ---- formatting

  const intlLocales = [locale, lang];
  const numberFormat = new Intl.NumberFormat(intlLocales, { maximumFractionDigits: 1 });
  const dateFormat = new Intl.DateTimeFormat(intlLocales, { dateStyle: 'long' });
  const monthFormat = new Intl.DateTimeFormat(intlLocales, { month: 'long', year: 'numeric' });
  const yearFormat = new Intl.DateTimeFormat(intlLocales, { year: 'numeric' });

  function bytesText(n) {
    const units = ['B', 'kB', 'MB', 'GB', 'TB'];
    let value = n;
    let unit = 0;
    while (value >= 1000 && unit < units.length - 1) {
      value /= 1000;
      unit++;
    }
    return numberFormat.format(value) + ' ' + units[unit];
  }

  function durationText(ms) {
    const total = Math.round(ms / 1000);
    const hours = Math.floor(total / 3600);
    const minutes = Math.floor((total % 3600) / 60);
    const seconds = String(total % 60).padStart(2, '0');
    return hours > 0
      ? hours + ':' + String(minutes).padStart(2, '0') + ':' + seconds
      : minutes + ':' + seconds;
  }

  const validMs = (ms) => typeof ms === 'number' && Number.isFinite(ms) && !Number.isNaN(new Date(ms).getTime());

  function dateText(ms) {
    return validMs(ms) ? dateFormat.format(new Date(ms)) : '';
  }

  // One date when everything is from one day in the visitor's time, else the
  // range as the visitor's language writes one.
  function rangeText(list) {
    let low = Infinity;
    let high = -Infinity;
    for (const ms of list) {
      if (!validMs(ms)) continue;
      if (ms < low) low = ms;
      if (ms > high) high = ms;
    }
    if (low === Infinity) return '';
    const a = new Date(low);
    const b = new Date(high);
    if (a.toDateString() === b.toDateString()) return dateFormat.format(a);
    if (typeof dateFormat.formatRange === 'function') {
      try {
        return dateFormat.formatRange(a, b);
      } catch (_) {
        // Falls through to two dates.
      }
    }
    return dateFormat.format(a) + ' – ' + dateFormat.format(b);
  }

  // A name from the manifest as a name in the visitor's file system: no folders,
  // no control characters, nothing a shell or an unzip tool reads as a path.
  function safeName(name, fallback) {
    let clean = String(name || '')
      .replace(/[\u0000-\u001f\u007f\u202a-\u202e\u2066-\u2069]/g, '')
      .replace(/[/\\:*?"<>|]/g, '_')
      .replace(/^[.\s]+/, '')
      .trim()
      .slice(0, 180);
    return clean || fallback;
  }

  function previewName(name) {
    const clean = safeName(name, 'photo');
    const dot = clean.lastIndexOf('.');
    return (dot > 0 ? clean.slice(0, dot) : clean) + '.jpg';
  }

  // What a screen reader says for a photo: its caption, else when it was taken.
  // A file name says little and may say more than the sender meant.
  function altOf(item) {
    if (item.caption) {
      const line = item.caption.split('\n')[0].trim();
      if (line) return line.length > 140 ? line.slice(0, 139) + '…' : line;
    }
    const date = dateText(item.captureMs);
    if (item.kind === 'video') return date ? t.videoFrom(date) : t.video;
    return date ? t.photoFrom(date) : t.photo;
  }

  function labelOf(item) {
    const alt = altOf(item);
    return item.kind === 'video' && item.dur ? alt + ', ' + durationText(item.dur) : alt;
  }

  // ---- details of one file, as the app's info sheet orders them

  const longDate = (zone) => new Intl.DateTimeFormat(intlLocales, Object.assign({ weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }, zone));
  const clockOf = (zone) => new Intl.DateTimeFormat(intlLocales, Object.assign({ hour: '2-digit', minute: '2-digit' }, zone));
  const localDate = longDate({});
  const localClock = clockOf({});
  const zonedDate = longDate({ timeZone: 'UTC' });
  const zonedClock = clockOf({ timeZone: 'UTC' });
  const oneDecimal = new Intl.NumberFormat(intlLocales, { minimumFractionDigits: 1, maximumFractionDigits: 1 });

  function offsetText(minutes) {
    if (minutes === 0) return 'UTC';
    const a = Math.abs(minutes);
    const m = a % 60;
    return 'UTC' + (minutes < 0 ? '-' : '+') + Math.floor(a / 60) + (m ? ':' + String(m).padStart(2, '0') : '');
  }

  function exposureText(seconds) {
    return seconds >= 1 ? numberFormat.format(seconds) + ' s' : '1/' + Math.round(1 / seconds) + ' s';
  }

  // Rows of [icon, line, second line], only for what the file has. The time is
  // the clock where it was taken when the app knew the zone, else this
  // browser's, then without a zone.
  function detailRows(item) {
    const md = item.md || {};
    const rows = [];
    if (validMs(item.captureMs)) {
      if (Number.isInteger(md.tz)) {
        const wall = new Date(item.captureMs + md.tz * 60000);
        rows.push(['cal', zonedDate.format(wall), zonedClock.format(wall) + ' (' + offsetText(md.tz) + ')']);
      } else {
        const at = new Date(item.captureMs);
        rows.push(['cal', localDate.format(at), localClock.format(at)]);
      }
    }
    if (md.place) rows.push(['pin', md.place]);
    if (item.caption) rows.push(['text', item.caption, null, 'caption']);
    // Many cameras repeat the make in the model: "Canon", "Canon EOS R6".
    const keepMake = md.make && !(md.model && md.model.toLowerCase().startsWith(md.make.toLowerCase()));
    const camera = [keepMake ? md.make : null, md.model].filter(Boolean).join(' ');
    const gear = [camera, md.lens].filter(Boolean).join(' · ');
    if (gear) rows.push(['camera', gear]);
    const exposure = [
      md.f ? 'f/' + numberFormat.format(md.f) : null,
      md.exp ? exposureText(md.exp) : null,
      md.iso ? 'ISO ' + md.iso : null,
      md.mm ? numberFormat.format(md.mm) + ' mm' : null,
    ].filter(Boolean).join(' · ');
    if (exposure) rows.push(['aperture', exposure]);
    const size = [
      item.w > 0 && item.h > 0 ? item.w + ' × ' + item.h : null,
      item.w > 0 && item.h > 0 ? oneDecimal.format(item.w * item.h / 1e6) + ' MP' : null,
      item.size > 0 ? bytesText(item.size) : null,
      item.kind === 'video' && item.dur > 0 ? durationText(item.dur) : null,
    ].filter(Boolean).join(' · ');
    if (size) rows.push([item.kind === 'video' ? 'play' : 'photo', size]);
    return rows;
  }

  // ---- the owner's edit: the picture's pixels toned by ed.t, the picture
  // turned by ed.a degrees about its centre, the largest upright rectangle inside
  // that, the part ed.c of it, brighter or darker by ed.b, and the quarter turns
  // r last. The app draws the same.

  // The largest upright rectangle inside a w by h frame turned by deg degrees.
  function straightened(w, h, deg) {
    const a = Math.abs(deg * Math.PI / 180);
    const sin = Math.sin(a);
    const cos = Math.cos(a);
    if (sin < 1e-12) return { w, h };
    const long = Math.max(w, h);
    const short = Math.min(w, h);
    if (short <= 2 * sin * cos * long || Math.abs(sin - cos) < 1e-10) {
      const x = short / 2;
      return w >= h ? { w: x / sin, h: x / cos } : { w: x / cos, h: x / sin };
    }
    const cos2 = cos * cos - sin * sin;
    return { w: (w * cos - h * sin) / cos2, h: (h * cos - w * sin) / cos2 };
  }

  // The crop of [ed] in a w by h frame: its size, and its centre measured from
  // the frame's centre in the turned picture, all in frame units.
  function cropIn(ed, w, h) {
    const s = straightened(w, h, ed.a);
    const c = ed.c;
    return {
      w: (c[2] - c[0]) * s.w,
      h: (c[3] - c[1]) * s.h,
      x: ((c[0] + c[2]) / 2 - 0.5) * s.w,
      y: ((c[1] + c[3]) / 2 - 0.5) * s.h,
    };
  }

  // The edit of [item] when it can be drawn: a picture of known size.
  function editOf(item) {
    return item.ed && item.kind !== 'video' && item.w > 0 && item.h > 0 ? item.ed : null;
  }

  // Width over height of [item] as seen, from a w by h frame.
  function shownAspect(item, ed, w, h) {
    let sw = w;
    let sh = h;
    if (ed) {
      const c = cropIn(ed, w, h);
      sw = c.w;
      sh = c.h;
    }
    if (item.r % 2 === 1) [sw, sh] = [sh, sw];
    return sw > 0 && sh > 0 ? sw / sh : 0;
  }

  // The brightness line c * (1 + 0.35 b) + 0.08 b as CSS: contrast() pivots on
  // the middle, so brightness() before it makes up the slope.
  function brightnessOf(ed) {
    if (!ed || !ed.b) return '';
    const contrast = 1 - 2 * 0.08 * ed.b;
    const brightness = (1 + 0.35 * ed.b) / contrast;
    return 'brightness(' + brightness.toFixed(4) + ') contrast(' + contrast.toFixed(4) + ')';
  }

  function aspectOf(item) {
    const a = shownAspect(item, editOf(item), item.w, item.h);
    if (!(a > 0)) return 1;
    return Math.min(2.6, Math.max(0.45, a));
  }

  // A tile draws the edit with container units: the picture is sized so the crop
  // covers the tile, centred, and turned about its centre.
  function editTile(tile, item) {
    const ed = editOf(item);
    if (!ed) return;
    const c = cropIn(ed, item.w, item.h);
    tile.classList.add('edited');
    tile.style.setProperty('--ew1', (item.w / c.w).toFixed(5));
    tile.style.setProperty('--ew2', (item.w / c.h).toFixed(5));
    tile.style.setProperty('--eh1', (item.h / c.w).toFixed(5));
    tile.style.setProperty('--eh2', (item.h / c.h).toFixed(5));
    tile.style.setProperty('--edit',
      'rotate(' + item.r * 90 + 'deg) ' +
      'translate(' + (-c.x / item.w * 100).toFixed(4) + '%, ' + (-c.y / item.h * 100).toFixed(4) + '%) ' +
      'rotate(' + ed.a + 'deg)');
    const brightness = brightnessOf(ed);
    if (brightness) tile.style.setProperty('--brightness', brightness);
  }

  // ---- the owner's tone, drawn into the pixels as the app draws it: the
  // picture is decoded, read back from a canvas, run through the steps of
  // tone.js, denoise and sharpen from detail.js after them, and made a picture
  // again, before brightness, crop and turns go on top. A tone that cannot be
  // drawn here leaves the picture as it was.

  // The tone of [item], or null.
  function toneOfItem(item) {
    return item && item.kind !== 'video' && item.ed && item.ed.t ? item.ed.t : null;
  }

  // What a picture drawn for [item] was toned with, to tell when the owner
  // changed it.
  function toneKey(item) {
    const tone = toneOfItem(item);
    return tone ? JSON.stringify(tone) : '';
  }

  // The long side of [item]'s original, which sets how far denoise and
  // sharpen reach in a smaller picture; 0 when the manifest does not say.
  function originalSideOf(item) {
    return Math.max(item.w || 0, item.h || 0);
  }

  // The long side an original is toned at: twice the screen's in device
  // pixels, and never above 4096, as in the app.
  function tonedOriginalSide() {
    const long = Math.max(screen.width || 0, screen.height || 0) * (window.devicePixelRatio || 1);
    return long > 0 ? Math.min(4096, Math.ceil(long * 2)) : 4096;
  }

  // Whether this browser hands back the pixels a canvas holds. One that guards
  // against fingerprinting may blank them or add noise, which a tone would
  // spread over the photo.
  let canvasReadable = null;
  function canReadCanvas() {
    if (canvasReadable !== null) return canvasReadable;
    canvasReadable = false;
    try {
      const canvas = document.createElement('canvas');
      canvas.width = 4;
      canvas.height = 1;
      const context = canvas.getContext('2d');
      const colours = [[203, 31, 88], [12, 240, 129], [77, 77, 200], [250, 250, 250]];
      colours.forEach(([r, g, b], x) => {
        context.fillStyle = 'rgb(' + r + ',' + g + ',' + b + ')';
        context.fillRect(x, 0, 1, 1);
      });
      const data = context.getImageData(0, 0, 4, 1).data;
      canvasReadable = colours.every((rgb, x) => rgb.every((v, c) => Math.abs(data[x * 4 + c] - v) <= 2));
    } catch (_) {
      canvasReadable = false;
    }
    return canvasReadable;
  }

  // The steps run on a worker of their own, started with the first toned
  // picture, so a large one holds up neither the page nor the keys' worker. A
  // browser that will not start it runs them on the page, a few milliseconds
  // at a time.
  let runTone = null;
  function toneRunner() {
    const source = document.getElementById('tone').textContent;
    const pending = new Map();
    let nextId = 1;
    let worker = null;
    let steps = null;
    const onPage = () => {
      if (worker) worker.terminate();
      worker = null;
      for (const resolve of pending.values()) resolve(null);
      pending.clear();
      if (steps) return;
      try {
        const script = document.createElement('script');
        script.textContent = source;
        document.head.append(script);
        steps = window.__tone.toneAndDetailSteps;
      } catch (_) {
        steps = null;
      }
    };
    // Pictures wait until the worker says it is up, so one that never starts
    // leaves their pixels here for the page to run.
    const started = new Promise((resolve) => {
      let up = false;
      const fallBack = () => {
        if (!up) onPage();
        resolve();
      };
      try {
        worker = new Worker(URL.createObjectURL(new Blob([source], { type: 'text/javascript' })));
        worker.onerror = () => {
          onPage();
          resolve();
        };
        worker.onmessage = (event) => {
          if (event.data.ready) {
            up = true;
            return resolve();
          }
          const done = pending.get(event.data.id);
          pending.delete(event.data.id);
          if (done) done(event.data.pixels);
        };
        setTimeout(fallBack, 15000);
      } catch (_) {
        fallBack();
      }
    });
    return async (pixels, width, height, tone, side) => {
      await started;
      if (worker) {
        return new Promise((resolve) => {
          const id = nextId++;
          pending.set(id, resolve);
          worker.postMessage({ id, pixels, width, height, tone, side }, [pixels.buffer]);
        });
      }
      if (!steps) return null;
      const run = steps(pixels, width, height, tone, side);
      let since = performance.now();
      for (;;) {
        const next = run.next();
        if (next.done) return next.value;
        if (performance.now() - since > 8) {
          await new Promise((resolve) => setTimeout(resolve));
          since = performance.now();
        }
      }
    };
  }

  // [tone] drawn into the w by h pixels [context] holds, [side] the original's
  // long side, see originalSideOf. False when it cannot be.
  async function toneOnto(context, w, h, tone, side) {
    if (!runTone) runTone = toneRunner();
    const pixels = await runTone(context.getImageData(0, 0, w, h).data, w, h, tone, side);
    if (!pixels) return false;
    context.putImageData(new ImageData(new Uint8ClampedArray(pixels.buffer), w, h), 0, 0);
    return true;
  }

  // Safari holds on to a canvas's pixels until it has no size.
  function dropCanvas(canvas) {
    canvas.width = 0;
    canvas.height = 0;
  }

  // [img], decoded, with [tone] drawn into its pixels, at most [maxSide] on its
  // long side, as the URL of a new picture of [type]. [side] is the original's
  // long side, see originalSideOf. Null when it cannot be.
  async function tonedUrl(img, tone, maxSide, type, side) {
    const nw = img.naturalWidth;
    const nh = img.naturalHeight;
    if (!(nw > 0 && nh > 0) || !canReadCanvas()) return null;
    const k = Math.min(1, maxSide / Math.max(nw, nh));
    const w = Math.max(1, Math.round(nw * k));
    const h = Math.max(1, Math.round(nh * k));
    const canvas = document.createElement('canvas');
    try {
      canvas.width = w;
      canvas.height = h;
      const context = canvas.getContext('2d');
      context.drawImage(img, 0, 0, w, h);
      if (!(await toneOnto(context, w, h, tone, side))) return null;
      const blob = await new Promise((resolve) => canvas.toBlob(resolve, type, 0.95));
      return blob ? URL.createObjectURL(blob) : null;
    } catch (_) {
      return null;
    } finally {
      dropCanvas(canvas);
    }
  }

  // A URL that shows the preview [blob] of [item], toned when its edit says so.
  async function previewUrl(blob, item) {
    const url = URL.createObjectURL(blob);
    const tone = toneOfItem(item);
    if (!tone) return url;
    const img = new Image();
    img.src = url;
    let toned = null;
    try {
      await img.decode();
      toned = await tonedUrl(img, tone, Infinity, 'image/jpeg', originalSideOf(item));
    } catch (_) {
      toned = null;
    }
    if (!toned) return url;
    URL.revokeObjectURL(url);
    return toned;
  }

  // ---- the album

  function orderOf(manifest) {
    const order = [];
    const seen = new Set();
    for (const section of manifest.sections) {
      for (const i of section.items) {
        if (!seen.has(i)) {
          seen.add(i);
          order.push(i);
        }
      }
    }
    return order;
  }

  function indexItems(manifest) {
    const items = [];
    for (const item of manifest.items) items[item.i] = item;
    return items;
  }

  function albumView(core, firstManifest) {
    let manifest = firstManifest;
    let items = indexItems(manifest);
    let order = orderOf(manifest);
    const tiles = new Map();
    const selection = new Set();
    let selecting = false;
    let lastPicked = null;
    let saving = false;
    let pending = null;
    let deferred = null;
    let lastPoll = Date.now();
    let polling = true;
    // The newest manifest fetched, also one still waiting behind the pill: what
    // the visitor sent counts as added as soon as any manifest says so.
    let latest = manifest;
    let sent = readSent(linkId);
    let mine = null;
    let sending = null;

    const view = {
      get manifest() { return manifest; },
      itemOf: (i) => items[i] || null,
      tileOf: (i) => {
        const tile = tiles.get(i);
        return tile && tile.isConnected ? tile : null;
      },
      afterLightbox: () => {
        if (deferred) {
          const next = deferred;
          deferred = null;
          apply(next, false);
        }
      },
    };

    const thumbs = thumbLoader(core, () => items);
    const lightbox = lightboxFor(core, thumbs, view);
    const uploads = uploader(core, view, {
      sent(entry) {
        sent = writeSent(linkId, [...sent, entry]);
        refreshMine();
      },
      progress(state) {
        sending = state;
        const b = page.querySelector('.add-btn');
        if (b) setAddLabel(b);
      },
    });
    const progress = progressPanel();
    const page = el('div', 'page');
    const pill = button('pill', '', () => takePending());
    pill.hidden = true;
    const pickBar = selectionBar();
    const scrubber = order.length > LONG_LINK ? scrubberFor(() => tilesInOrder()) : null;
    let chips = null;
    let parts = null;

    {
      const ups = upIndex(manifest);
      const kept = sent.filter((e) => ups.has(e.id) || Date.now() - e.ms < SENT_DAYS * 86400000);
      if (kept.length !== sent.length) sent = writeSent(linkId, kept);
    }

    document.title = manifest.title || document.title;
    root.replaceChildren(page, pill, pickBar.node);
    if (scrubber) root.append(scrubber.node);
    lightbox.setItems(items, order);
    render();
    streaming.attach(core, view);
    window.__viewerReady = true;

    function tilesInOrder() {
      const list = [];
      for (const i of order) {
        const tile = view.tileOf(i);
        if (tile) list.push({ tile, ms: items[i].captureMs });
      }
      return list;
    }

    function render() {
      thumbs.reset();
      tiles.clear();
      const head = header();
      mine = mineNode();
      page.replaceChildren(head, ...(mine ? [mine] : []), progress.node);
      if (parts) page.append(parts);
      chips = sectionChips();
      if (chips) page.append(chips.node);
      if (order.length === 0) page.append(el('p', 'empty', t.nothing));
      manifest.sections.forEach((section, n) => {
        if (section.items.length === 0) return;
        const block = el('section', 'sec');
        if (section.title) {
          const h = el('h2', null, section.title);
          h.id = 'sec-' + n;
          block.append(h);
        }
        const grid = el('div', 'grid');
        for (const i of section.items) {
          if (items[i]) grid.append(tileFor(i));
        }
        block.append(grid);
        page.append(block);
      });
      page.append(el('p', 'foot', 'Noxbox'));
      page.classList.toggle('selecting', selecting);
      if (chips) chips.watch();
      if (scrubber) scrubber.refresh();
    }

    function header() {
      const head = el('header', 'head');
      const titles = el('div', 'titles');
      if (manifest.title) titles.append(el('h1', null, manifest.title));
      const when = rangeText(order.map((i) => items[i].captureMs));
      if (when) titles.append(el('p', 'when', when));
      const photos = order.filter((i) => items[i].kind !== 'video').length;
      const videos = order.length - photos;
      const counts = [];
      if (photos > 0) counts.push(t.photos(photos));
      if (videos > 0) counts.push(t.videos(videos));
      const facts = [];
      if (counts.length) facts.push(counts.join(', '));
      if (manifest.originals) {
        const total = zipEntries(manifest).reduce((sum, e) => sum + e.size, 0);
        if (total > 0) facts.push(bytesText(total));
      }
      if (facts.length) titles.append(el('p', 'facts', facts.join(' · ')));
      if (validMs(manifest.expiresMs)) titles.append(el('p', 'facts', t.until(dateText(manifest.expiresMs))));
      if (canAdd() && manifest.add.waiting > 0) titles.append(el('p', 'facts', t.waitingLine(manifest.add.waiting)));
      head.append(titles);

      const actions = el('div', 'actions');
      if (!touch && fineHover) {
        const qr = el('button', 'btn icon-btn');
        qr.type = 'button';
        setIcon(qr, 'qr', t.qr);
        qr.addEventListener('click', () => showQr(qr));
        actions.append(qr);
      }
      if (canAdd()) {
        const addButton = button('btn add-btn', '', () => uploads.open());
        setAddLabel(addButton);
        actions.append(addButton);
      }
      if (order.length > 1) {
        const pick = button('btn', selecting ? t.cancel : t.select, () => setSelecting(!selecting));
        pick.setAttribute('aria-pressed', selecting ? 'true' : 'false');
        actions.append(pick);
      }
      if (order.length > 0) {
        const all = button('btn', t.downloadAll);
        all.disabled = saving;
        all.addEventListener('click', () => saveEntries(zipEntries(manifest), zipName(manifest)));
        actions.append(all);
      }
      head.append(actions);
      return head;
    }

    function canAdd() {
      return !!(manifest.add && manifest.add.untilMs > Date.now());
    }

    // While files go out with the sheet closed, the button says how far.
    function setAddLabel(b) {
      b.replaceChildren(icon('plus'), document.createTextNode(sending ? sending.text : t.addPhotos));
    }

    // ---- what this browser sent, and what became of it

    function upIndex(m) {
      const map = new Map();
      for (const item of m.items) {
        for (const id of item.up || []) map.set(id, item.i);
      }
      return map;
    }

    function mineNode() {
      if (sent.length === 0) return null;
      const box = el('section', 'mine');
      const head = el('div', 'mine-head');
      head.append(el('h2', null, t.yours));
      head.append(button('btn small quiet', t.forget, () => {
        forgetSent(linkId);
        sent = [];
        refreshMine();
      }));
      box.append(head, el('p', 'mine-note', t.yoursNote));
      const row = el('div', 'mine-row');
      const ups = upIndex(latest);
      const auto = !!(latest.add && latest.add.auto);
      for (const entry of [...sent].reverse()) {
        const i = ups.get(entry.id);
        const added = i !== undefined;
        const status = added ? t.added : auto ? t.soon : t.approval;
        const cell = added ? button('mine-item added') : el('div', 'mine-item');
        cell.dataset.up = entry.id;
        const pic = el('span', 'mine-pic');
        if (entry.t) {
          const img = el('img');
          img.alt = '';
          img.src = entry.t;
          pic.append(img);
        } else {
          pic.classList.add('none');
          pic.append(icon(entry.k === 'video' ? 'play' : 'photo'));
        }
        if (entry.k === 'video' && entry.t) pic.append(el('span', 'up-play'));
        const label = el('span', 'mine-state', status);
        if (added) {
          label.prepend(icon('check'));
          cell.setAttribute('aria-label', status);
          cell.addEventListener('click', () => openMine(i, cell));
        }
        cell.append(pic, label);
        row.append(cell);
      }
      box.append(row);
      return box;
    }

    function refreshMine() {
      const next = mineNode();
      if (mine && mine.isConnected) {
        if (next) mine.replaceWith(next);
        else mine.remove();
      } else if (next) {
        const head = page.querySelector('.head');
        if (head) head.after(next);
      }
      mine = next;
    }

    // An added one may still wait behind the pill; then that goes in first.
    function openMine(i, from) {
      if (!items[i] && pending) {
        const next = pending;
        pending = null;
        pill.hidden = true;
        apply(next, false);
      }
      if (items[i]) lightbox.open(i, from && from.isConnected ? from : view.tileOf(i));
    }

    // Every 30 seconds while something sent in the last two hours is not in
    // yet, else every 3 minutes.
    function pollEvery() {
      const ups = upIndex(latest);
      const soon = sent.some((e) => !ups.has(e.id) && Date.now() - e.ms < 2 * 3600000);
      return soon ? 30000 : POLL_MS;
    }

    function tileFor(i) {
      const item = items[i];
      const tile = el('button', 'tile');
      tile.type = 'button';
      tile.style.setProperty('--a', aspectOf(item).toFixed(3));
      if (item.r) tile.classList.add('turn' + item.r);
      editTile(tile, item);
      tile.setAttribute('aria-label', labelOf(item));
      tile.dataset.i = i;
      if (item.kind === 'video') tile.append(el('span', 'badge', item.dur ? durationText(item.dur) : ''));
      const check = el('span', 'check');
      check.setAttribute('aria-hidden', 'true');
      check.append(icon('check'));
      tile.append(check);
      if (selecting) tile.setAttribute('aria-pressed', selection.has(i) ? 'true' : 'false');
      if (selection.has(i)) tile.classList.add('picked');
      tile.addEventListener('click', (event) => {
        if (selecting) return pickTile(i, event.shiftKey);
        lightbox.open(i, tile);
      });
      thumbs.observe(tile, i);
      if (!tiles.has(i)) tiles.set(i, tile);
      return tile;
    }

    // ---- choosing some

    function setSelecting(on) {
      selecting = on;
      if (!on) {
        selection.clear();
        lastPicked = null;
      }
      page.classList.toggle('selecting', on);
      for (const tile of page.querySelectorAll('.tile')) {
        const i = Number(tile.dataset.i);
        tile.classList.toggle('picked', selection.has(i));
        if (on) tile.setAttribute('aria-pressed', selection.has(i) ? 'true' : 'false');
        else tile.removeAttribute('aria-pressed');
      }
      const head = page.querySelector('.head');
      if (head) head.replaceWith(header());
      pickBar.update();
    }

    // A tap turns one on or off; Shift takes everything from the last one on.
    function pickTile(i, range) {
      let changed = [i];
      const a = range && lastPicked !== null ? order.indexOf(lastPicked) : -1;
      const b = order.indexOf(i);
      if (a >= 0 && b >= 0) {
        changed = order.slice(Math.min(a, b), Math.max(a, b) + 1);
        for (const j of changed) selection.add(j);
      } else if (selection.has(i)) {
        selection.delete(i);
      } else {
        selection.add(i);
      }
      lastPicked = i;
      for (const j of changed) {
        for (const tile of page.querySelectorAll('.tile[data-i="' + j + '"]')) {
          tile.classList.toggle('picked', selection.has(j));
          tile.setAttribute('aria-pressed', selection.has(j) ? 'true' : 'false');
        }
      }
      pickBar.update();
    }

    function selectionBar() {
      const node = el('div', 'pickbar');
      node.hidden = true;
      node.setAttribute('role', 'region');
      node.setAttribute('aria-label', t.select);
      const label = el('span', 'pick-count');
      label.setAttribute('aria-live', 'polite');
      const save = button('btn primary', t.download, () => {
        const chosen = order.filter((i) => selection.has(i));
        if (chosen.length === 1) {
          downloadOne(core, items[chosen[0]], chosen[0]);
        } else if (chosen.length > 1) {
          saveEntries(zipEntries(manifest, new Set(chosen)), zipName(manifest));
        }
      });
      const cancel = button('btn', t.cancel, () => setSelecting(false));
      node.append(label, save, cancel);
      return {
        node,
        update() {
          node.hidden = !selecting;
          document.body.classList.toggle('picking', selecting);
          label.textContent = selection.size > 0 ? t.selected(selection.size) : t.chooseSome;
          save.disabled = selection.size === 0 || saving;
        },
      };
    }

    document.addEventListener('keydown', (event) => {
      if (event.key === 'Escape' && selecting && document.getElementById('lb').hidden && !document.querySelector('.modal')) {
        setSelecting(false);
      }
    });

    // ---- saving many

    async function saveEntries(entries, name) {
      if (saving || entries.length === 0) return;
      saving = true;
      for (const b of page.querySelectorAll('.head .btn')) if (b.textContent === t.downloadAll) b.disabled = true;
      pickBar.update();
      try {
        const shown = await downloadAll(core, manifest, entries, name, progress);
        if (shown) {
          if (parts) parts.remove();
          parts = shown;
          progress.node.after(parts);
        }
      } finally {
        saving = false;
        for (const b of page.querySelectorAll('.head .btn')) if (b.textContent === t.downloadAll) b.disabled = false;
        pickBar.update();
      }
    }

    // ---- sections and dates

    function sectionChips() {
      const titled = [];
      manifest.sections.forEach((section, n) => {
        if (section.title && section.items.some((i) => items[i])) titled.push({ n, title: section.title });
      });
      if (titled.length < 2) return null;
      const node = el('nav', 'chips');
      node.setAttribute('aria-label', t.sections);
      const row = el('div', 'chip-row');
      const buttons = titled.map(({ n, title }) => {
        const chip = button('chip', title, () => {
          const target = document.getElementById('sec-' + n);
          if (target) target.scrollIntoView({ behavior: still() ? 'auto' : 'smooth', block: 'start' });
        });
        chip.dataset.n = n;
        row.append(chip);
        return chip;
      });
      node.append(row);
      let frame = 0;
      let current = -1;
      const mark = () => {
        frame = 0;
        const line = node.getBoundingClientRect().bottom + 8;
        let active = 0;
        titled.forEach(({ n }, k) => {
          const h = document.getElementById('sec-' + n);
          if (h && h.getBoundingClientRect().top <= line) active = k;
        });
        if (active === current) return;
        current = active;
        buttons.forEach((b, k) => {
          b.classList.toggle('on', k === active);
          if (k === active) b.setAttribute('aria-current', 'true');
          else b.removeAttribute('aria-current');
        });
        const chip = buttons[active];
        const left = chip.offsetLeft - row.clientWidth / 2 + chip.clientWidth / 2;
        row.scrollTo({ left, behavior: still() ? 'auto' : 'smooth' });
      };
      const onScroll = () => {
        if (!node.isConnected) return window.removeEventListener('scroll', onScroll);
        if (!frame) frame = requestAnimationFrame(mark);
      };
      return {
        node,
        watch() {
          window.addEventListener('scroll', onScroll, { passive: true });
          mark();
        },
      };
    }

    // ---- what arrived since

    function signature(m, skip) {
      return JSON.stringify([
        m.sections.map((s) => [s.title, s.items.filter((i) => !skip || !skip.has(i))]),
        m.items.filter((item) => !skip || !skip.has(item.i)),
      ]);
    }

    const headSignature = (m) => JSON.stringify([m.title, m.expiresMs, m.originals, m.details,
      m.add ? [m.add.untilMs, m.add.waiting, m.add.auto] : null]);

    async function poll() {
      if (!polling || document.hidden) return;
      lastPoll = Date.now();
      const opened = await core.call('openManifest', { ifChanged: true });
      if (opened.status === 'same') return;
      if (opened.status !== 'ok') {
        // Gone, expired or newer: what is on screen stays until the visitor leaves.
        if (opened.status === 'gone' || opened.status === 'expired' || opened.status === 'newer') polling = false;
        if (opened.status === 'gone' || opened.status === 'expired') {
          forgetSent(linkId);
          sent = [];
          refreshMine();
        }
        return;
      }
      const next = opened.manifest;
      latest = next;
      const nextItems = indexItems(next);
      const nextOrder = orderOf(next);
      const shown = new Set(order);
      const added = nextOrder.filter((i) => !shown.has(i));
      const addedSet = new Set(added);
      if (added.length > 0) {
        pending = next;
        const videos = added.every((i) => nextItems[i].kind === 'video');
        pill.textContent = t.newItems(added.length, videos);
        pill.hidden = false;
      } else {
        pending = null;
        pill.hidden = true;
      }
      // What left, or changed, goes now and quietly; what is new waits for the pill.
      const quiet = added.length > 0 ? {
        title: next.title,
        originals: next.originals,
        expiresMs: next.expiresMs,
        details: next.details,
        add: next.add,
        sections: next.sections.map((s) => ({ title: s.title, items: s.items.filter((i) => !addedSet.has(i)) })),
        items: next.items.filter((item) => !addedSet.has(item.i)),
      } : next;
      if (signature(quiet) !== signature(manifest)) apply(quiet, false);
      else if (headSignature(quiet) !== headSignature(manifest)) {
        manifest = quiet;
        const head = page.querySelector('.head');
        if (head) head.replaceWith(header());
      }
      refreshMine();
    }

    function apply(next, scrollToNew) {
      if (!lightbox.closed()) {
        deferred = next;
        return;
      }
      const before = new Set(order);
      manifest = next;
      items = indexItems(next);
      order = orderOf(next);
      for (const i of [...selection]) if (!items[i]) selection.delete(i);
      thumbs.forget((i) => !items[i]);
      lightbox.setItems(items, order);
      document.title = manifest.title || 'Photos';
      const y = window.scrollY;
      render();
      if (!scrollToNew) {
        window.scrollTo(0, y);
        return;
      }
      const fresh = order.filter((i) => !before.has(i));
      for (const i of fresh) {
        const tile = view.tileOf(i);
        if (tile) tile.classList.add('fresh');
      }
      const first = fresh.length ? view.tileOf(fresh[0]) : null;
      if (first) first.scrollIntoView({ behavior: still() ? 'auto' : 'smooth', block: 'center' });
      else window.scrollTo(0, y);
    }

    function takePending() {
      pill.hidden = true;
      if (!pending) return;
      const next = pending;
      pending = null;
      apply(next, true);
    }

    setInterval(() => {
      if (Date.now() - lastPoll >= pollEvery()) poll();
    }, 10000);
    document.addEventListener('visibilitychange', () => {
      if (!document.hidden && Date.now() - lastPoll >= pollEvery()) poll();
    });
    window.__viewerPoll = poll;

    // Files dropped anywhere on the page go into the upload sheet, and never
    // make the browser leave the page to show them.
    const hint = el('div', 'drop-hint', t.dropPage);
    hint.setAttribute('aria-hidden', 'true');
    document.body.append(hint);
    const hasFiles = (event) => !!event.dataTransfer && [...event.dataTransfer.types].includes('Files');
    const lightboxOpen = () => !document.getElementById('lb').hidden;
    let dragDepth = 0;
    document.addEventListener('dragenter', (event) => {
      if (!hasFiles(event)) return;
      dragDepth++;
      if (canAdd() && !uploads.isOpen() && !lightboxOpen()) document.body.classList.add('dropping');
    });
    document.addEventListener('dragleave', (event) => {
      if (!hasFiles(event)) return;
      dragDepth = Math.max(0, dragDepth - 1);
      if (dragDepth === 0) document.body.classList.remove('dropping');
    });
    document.addEventListener('dragover', (event) => {
      if (!hasFiles(event)) return;
      event.preventDefault();
      event.dataTransfer.dropEffect = canAdd() && !lightboxOpen() ? 'copy' : 'none';
    });
    document.addEventListener('drop', (event) => {
      if (!hasFiles(event)) return;
      event.preventDefault();
      dragDepth = 0;
      document.body.classList.remove('dropping');
      if (!canAdd() || lightboxOpen()) return;
      const files = [...event.dataTransfer.files];
      if (files.length) uploads.open(files);
    });
    window.__viewerUploads = uploads;

    return view;
  }

  // Small previews load when near the screen, a few at a time, newest request
  // first, and the oldest are let go when a very long album has been scrolled.
  // A photo in an album and in one of its sub-albums has a tile in each, and
  // its preview goes into both.
  function thumbLoader(core, itemsNow) {
    const urls = new Map();
    const tonedWith = new Map();
    const tiles = new Map();
    const wanted = [];
    const waiting = new Set();
    let active = 0;

    const tilesOf = (i) => tiles.get(i) || [];
    const near = (i) => [...tilesOf(i)].some((tile) => tile.dataset.near === '1');

    function show(tile, url, known) {
      let img = tile.querySelector('img');
      if (!img) {
        img = el('img');
        img.alt = '';
        img.decoding = 'async';
        img.draggable = false;
        tile.prepend(img);
      }
      if (known) img.classList.add('in', 'now');
      else img.onload = () => img.classList.add('in');
      img.src = url;
    }

    function pump() {
      while (active < THUMB_FETCHES && wanted.length > 0) {
        const i = wanted.pop();
        if (!waiting.has(i)) continue;
        waiting.delete(i);
        const item = itemsNow()[i];
        if (!item) continue;
        active++;
        core.call('preview', { i, slot: item.hasS ? 's' : 'l' }).then(async (result) => {
          const url = result.status === 'ok'
            ? await previewUrl(new Blob([result.bytes], { type: 'image/jpeg' }), item)
            : null;
          active--;
          if (url) {
            urls.set(i, url);
            tonedWith.set(i, toneKey(item));
            for (const tile of tilesOf(i)) show(tile, url, false);
            trim();
          }
          pump();
        });
      }
    }

    function trim() {
      if (urls.size <= THUMBS_KEPT) return;
      for (const [i, url] of urls) {
        if (near(i)) continue;
        URL.revokeObjectURL(url);
        urls.delete(i);
        for (const tile of tilesOf(i)) {
          const img = tile.querySelector('img');
          if (img) img.remove();
        }
        if (urls.size <= THUMBS_KEPT) break;
      }
    }

    const watcher = new IntersectionObserver((entries) => {
      for (const entry of entries) {
        const tile = entry.target;
        const i = Number(tile.dataset.i);
        tile.dataset.near = entry.isIntersecting ? '1' : '0';
        if (entry.isIntersecting) {
          const item = itemsNow()[i];
          if (urls.has(i)) {
            if (!tile.querySelector('img')) show(tile, urls.get(i), true);
          } else if (item && !waiting.has(i) && (item.hasS || item.hasL)) {
            waiting.add(i);
            wanted.push(i);
          }
        } else if (!near(i)) {
          waiting.delete(i);
        }
      }
      pump();
    }, { rootMargin: '700px 0px' });

    return {
      observe(tile, i) {
        if (!tiles.has(i)) tiles.set(i, new Set());
        tiles.get(i).add(tile);
        if (urls.has(i)) show(tile, urls.get(i), true);
        watcher.observe(tile);
      },
      reset() {
        watcher.disconnect();
        tiles.clear();
        waiting.clear();
        wanted.length = 0;
      },
      // Lets go of what left, and of what was toned otherwise than it is now.
      forget(gone) {
        for (const [i, url] of urls) {
          if (!gone(i) && tonedWith.get(i) === toneKey(itemsNow()[i])) continue;
          URL.revokeObjectURL(url);
          urls.delete(i);
        }
      },
      urlOf: (i) => urls.get(i),
    };
  }

  // ---- saving

  let sayTimer = 0;
  let sayCancel = null;

  // Progress changes the text alone, so Cancel stays under the finger.
  function say(text, cancel, action) {
    clearTimeout(sayTimer);
    if (text && cancel && cancel === sayCancel && !statusBar.hidden) {
      statusBar.firstChild.textContent = text;
      return;
    }
    sayCancel = cancel || null;
    statusBar.replaceChildren();
    if (!text) {
      statusBar.hidden = true;
      return;
    }
    statusBar.hidden = false;
    statusBar.append(el('span', null, text));
    if (action) statusBar.append(button(null, action.label, action.run));
    if (cancel) statusBar.append(button(null, t.cancel, cancel));
  }

  function sayBriefly(text) {
    say(text);
    sayTimer = setTimeout(() => say(null), 5000);
  }

  // The bar under the header for Download all. The line at the bottom says the
  // same while the bar is scrolled out of sight.
  function progressPanel() {
    const node = el('div', 'progress');
    node.hidden = true;
    const line = el('div', 'progress-line');
    const label = el('span', 'progress-text');
    const cancel = button('btn small', t.cancel);
    line.append(label, cancel);
    const track = el('div', 'progress-track');
    track.setAttribute('role', 'progressbar');
    track.setAttribute('aria-valuemin', '0');
    track.setAttribute('aria-valuemax', '100');
    const bar = el('div', 'progress-bar');
    track.append(bar);
    node.append(line, track);
    let onScreen = true;
    let current = null;
    new IntersectionObserver((entries) => {
      onScreen = entries[entries.length - 1].isIntersecting;
      if (!current) return;
      if (onScreen) say(null);
      else say(current.text, current.stop);
    }).observe(node);
    cancel.addEventListener('click', () => current && current.stop());
    return {
      node,
      show(text, fraction, stop) {
        current = { text, stop };
        node.hidden = false;
        label.textContent = text;
        const percent = Math.max(0, Math.min(100, Math.round(fraction * 100)));
        bar.style.width = percent + '%';
        track.setAttribute('aria-valuenow', String(percent));
        track.setAttribute('aria-valuetext', text);
        if (!onScreen) say(text, stop);
      },
      hide() {
        current = null;
        node.hidden = true;
        bar.style.width = '0%';
      },
    };
  }

  function hand(blob, name) {
    const url = URL.createObjectURL(blob);
    const a = el('a');
    a.href = url;
    a.download = name;
    a.style.display = 'none';
    document.body.append(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 120000);
  }

  // Chunks kept as small blobs, which browsers may keep on disk.
  function blobSink() {
    const parts = [];
    return {
      async write(chunk) { parts.push(new Blob([chunk])); },
      finish: (type) => new Blob(parts, { type }),
    };
  }

  async function diskSink(suggestedName) {
    const handle = await window.showSaveFilePicker({ suggestedName });
    const writable = await handle.createWritable();
    return {
      write: (chunk) => writable.write(chunk),
      close: () => writable.close(),
      abort: () => writable.abort(),
    };
  }

  const canUseDisk = () => typeof window.showSaveFilePicker === 'function';

  // What saving one item means: the original when the link has it, else the
  // large preview, which is a JPEG whatever the file was.
  // ---- the facts a saved JPEG carries: on a link with Show details, the date
  // with its zone, camera, lens and exposure; with Include the coordinates also
  // the spot. The same tags and roundings as the app's edited copies, so a photo
  // saved here files on its day and place in whatever app opens it. Orientation
  // is 1: previews and drawn copies are upright already. Originals leave as
  // they are, with their own EXIF.

  const exifSegments = new WeakMap();

  function exifOf(item) {
    if (!item || !item.details || item.kind === 'video') return null;
    if (!exifSegments.has(item)) exifSegments.set(item, buildExif(item));
    return exifSegments.get(item);
  }

  function buildExif(item) {
    const md = item.md || {};
    const utf8 = new TextEncoder();
    const ascii = (text) => {
      const bytes = utf8.encode(text);
      const out = new Uint8Array(bytes.length + 1);
      out.set(bytes);
      return { type: 2, count: out.length, data: out };
    };
    const rationals = (pairs) => {
      const out = new Uint8Array(pairs.length * 8);
      const view = new DataView(out.buffer);
      pairs.forEach(([n, d], k) => {
        view.setUint32(k * 8, n >>> 0, true);
        view.setUint32(k * 8 + 4, d >>> 0, true);
      });
      return { type: 5, count: pairs.length, data: out };
    };
    const short = (v) => {
      const out = new Uint8Array(2);
      new DataView(out.buffer).setUint16(0, v, true);
      return { type: 3, count: 1, data: out };
    };
    const two = (v) => String(v).padStart(2, '0');

    const image = [];
    if (md.make) image.push([0x010f, ascii(md.make)]);
    if (md.model) image.push([0x0110, ascii(md.model)]);
    image.push([0x0112, short(1)]);

    const shot = [];
    if (validMs(item.captureMs)) {
      const zoned = Number.isInteger(md.tz);
      const wall = new Date(item.captureMs + (zoned ? md.tz * 60000 : 0));
      const parts = zoned
        ? [wall.getUTCFullYear(), wall.getUTCMonth() + 1, wall.getUTCDate(), wall.getUTCHours(), wall.getUTCMinutes(), wall.getUTCSeconds()]
        : [wall.getFullYear(), wall.getMonth() + 1, wall.getDate(), wall.getHours(), wall.getMinutes(), wall.getSeconds()];
      const [y, mo, d, h, mi, se] = parts;
      shot.push([0x9003, ascii(String(y).padStart(4, '0') + ':' + two(mo) + ':' + two(d) + ' ' + two(h) + ':' + two(mi) + ':' + two(se))]);
      if (zoned) {
        const abs = Math.abs(md.tz);
        shot.push([0x9011, ascii((md.tz < 0 ? '-' : '+') + two(Math.floor(abs / 60)) + ':' + two(abs % 60))]);
      }
    }
    if (md.exp) {
      let pair = [Math.round(md.exp * 10000), 10000];
      if (md.exp < 1) {
        const per = 1 / md.exp;
        const whole = Math.round(per);
        if (Math.abs(per - whole) <= whole * 0.01) pair = [1, whole];
      }
      shot.push([0x829a, rationals([pair])]);
    }
    if (md.f) shot.push([0x829d, rationals([[Math.round(md.f * 100), 100]])]);
    // ISOSpeedRatings is a short; above its range the standard writes 65535.
    if (md.iso) shot.push([0x8827, short(Math.min(md.iso, 65535))]);
    if (md.mm) shot.push([0x920a, rationals([[Math.round(md.mm * 1000), 1000]])]);
    if (md.lens) shot.push([0xa434, ascii(md.lens)]);
    if (shot.length) shot.push([0x9000, { type: 7, count: 4, data: utf8.encode('0232') }]);

    const gps = [];
    if (typeof md.lat === 'number' && typeof md.lon === 'number') {
      // Degrees, minutes and seconds to a hundredth, as EXIF writes a position.
      const dms = (value) => {
        const degrees = Math.floor(value);
        const minutesAll = (value - degrees) * 60;
        const minutes = Math.floor(minutesAll);
        return rationals([[degrees, 1], [minutes, 1], [Math.round((minutesAll - minutes) * 6000), 100]]);
      };
      gps.push([0x0000, { type: 1, count: 4, data: new Uint8Array([2, 3, 0, 0]) }]);
      gps.push([0x0001, ascii(md.lat < 0 ? 'S' : 'N')]);
      gps.push([0x0002, dms(Math.abs(md.lat))]);
      gps.push([0x0003, ascii(md.lon < 0 ? 'W' : 'E')]);
      gps.push([0x0004, dms(Math.abs(md.lon))]);
    }

    // Pointers to the two sub-directories, filled in once their place is known.
    const pointer = () => ({ type: 4, count: 1, data: new Uint8Array(4) });
    const exifPointer = shot.length ? pointer() : null;
    const gpsPointer = gps.length ? pointer() : null;
    if (exifPointer) image.push([0x8769, exifPointer]);
    if (gpsPointer) image.push([0x8825, gpsPointer]);

    // EXIF wants every directory's tags in ascending order.
    const byTag = (a, b) => a[0] - b[0];
    const dirs = [image.sort(byTag), shot.sort(byTag), gps.sort(byTag)].filter((d) => d.length);
    const sizeOf = (dir) => 2 + dir.length * 12 + 4 +
      dir.reduce((sum, [, e]) => sum + (e.data.length > 4 ? e.data.length + (e.data.length & 1) : 0), 0);
    const offsets = [];
    let at = 8;
    for (const dir of dirs) {
      offsets.push(at);
      at += sizeOf(dir);
    }
    const setPointer = (entry, offset) => new DataView(entry.data.buffer).setUint32(0, offset, true);
    if (exifPointer) setPointer(exifPointer, offsets[dirs.indexOf(shot)]);
    if (gpsPointer) setPointer(gpsPointer, offsets[dirs.indexOf(gps)]);

    const tiff = new Uint8Array(at);
    const view = new DataView(tiff.buffer);
    tiff.set([0x49, 0x49, 0x2a, 0x00]);
    view.setUint32(4, 8, true);
    dirs.forEach((dir, n) => {
      let p = offsets[n];
      let extra = p + 2 + dir.length * 12 + 4;
      view.setUint16(p, dir.length, true);
      p += 2;
      for (const [tag, e] of dir) {
        view.setUint16(p, tag, true);
        view.setUint16(p + 2, e.type, true);
        view.setUint32(p + 4, e.count, true);
        if (e.data.length <= 4) {
          tiff.set(e.data, p + 8);
        } else {
          view.setUint32(p + 8, extra, true);
          tiff.set(e.data, extra);
          extra += e.data.length + (e.data.length & 1);
        }
        p += 12;
      }
      view.setUint32(p, 0, true);
    });

    const length = 2 + 6 + tiff.length;
    if (length > 0xffff) return null;
    const segment = new Uint8Array(2 + length);
    segment.set([0xff, 0xe1, length >> 8, length & 0xff, 0x45, 0x78, 0x69, 0x66, 0, 0]);
    segment.set(tiff, 10);
    return segment;
  }

  // [bytes] of a JPEG with [segment] after the start, or after a JFIF header
  // there, which wants to come first. Anything else comes back as it was.
  function withExif(bytes, segment) {
    if (!segment || bytes.length < 4 || bytes[0] !== 0xff || bytes[1] !== 0xd8) return bytes;
    let at = 2;
    if (bytes[2] === 0xff && bytes[3] === 0xe0) at = 4 + ((bytes[4] << 8) | bytes[5]);
    if (at > bytes.length) return bytes;
    const out = new Uint8Array(bytes.length + segment.length);
    out.set(bytes.subarray(0, at), 0);
    out.set(segment, at);
    out.set(bytes.subarray(at), at + segment.length);
    return out;
  }

  async function blobWithExif(blob, item) {
    const segment = exifOf(item);
    if (!blob || !segment) return blob;
    return new Blob([withExif(new Uint8Array(await blob.arrayBuffer()), segment)], { type: 'image/jpeg' });
  }

  function saved(item) {
    return item.hasO
      ? { name: safeName(item.fileName, 'file'), size: item.size, original: true }
      : {
        name: previewName(item.fileName),
        size: Math.max(0, item.lBytes - 41) + (exifOf(item)?.length || 0),
        original: false,
      };
  }

  async function* bytesOf(core, item, i, control) {
    if (item.hasO) {
      yield* core.stream(i, control);
      return;
    }
    const result = await core.call('preview', { i, slot: 'l' });
    if (result.status !== 'ok') throw new Error(result.status === 'none' ? 'gone' : 'network');
    yield withExif(result.bytes, exifOf(item));
  }

  async function downloadOne(core, item, i) {
    if (!item || (!item.hasO && !item.hasL)) return;
    const what = saved(item);
    let disk = null;
    if (what.size > BLOB_LIMIT) {
      if (!canUseDisk()) return sayBriefly(t.tooLarge);
      try {
        disk = await diskSink(what.name);
      } catch (_) {
        return;
      }
    }
    const control = {};
    let stopped = false;
    const stop = () => {
      stopped = true;
      if (control.cancel) control.cancel();
    };
    say(t.saving(0), stop);
    const sink = disk || blobSink();
    try {
      let done = 0;
      for await (const chunk of bytesOf(core, item, i, control)) {
        await sink.write(chunk);
        done += chunk.length;
        if (what.size > 0 && !stopped) {
          say(t.saving(Math.min(100, Math.floor(done / what.size * 100))), stop);
        }
      }
      if (stopped) {
        if (disk) await disk.abort();
        return say(null);
      }
      if (disk) await disk.close();
      else hand(sink.finish('application/octet-stream'), what.name);
      sayBriefly(t.saved);
    } catch (_) {
      if (disk) await disk.abort().catch(() => {});
      sayBriefly(t.saveFailed);
    }
  }

  // ---- an edited photo as a file: the picture this page shows, drawn again
  // from the largest one the link has and made a JPEG, as the app makes an
  // edited copy. The tone goes over the whole picture, then come the crop with
  // its straightening, the brightness and the quarter turns.

  // Whether [item] shows here otherwise than its file: toned, cropped,
  // straightened, brighter or darker, or turned. A browser that guards its
  // canvas pixels gets the file, as nothing drawn there would be faithful.
  function showsEdited(item) {
    return !!item && item.kind !== 'video' && (item.hasO || item.hasL) &&
      (!!editOf(item) || !!toneOfItem(item) || item.r !== 0) && canReadCanvas();
  }

  // Whether this page may decode [item]'s original into a picture: a photo in
  // a format browsers read, small enough to hold. HEIC only Safari reads, which
  // the decode tells.
  function drawableOriginal(item) {
    return !!item && item.hasO && item.kind === 'image' && item.size > 0 && item.size <= ORIGINAL_DRAW_LIMIT &&
      /^image\/(jpeg|png|webp|gif|avif|bmp|heic|heif)$/i.test(item.mime || '');
  }

  function editedName(item) {
    const clean = safeName(item.fileName, 'photo');
    const dot = clean.lastIndexOf('.');
    return (dot > 0 ? clean.slice(0, dot) : clean) + ' (edited).jpg';
  }

  // The brightness line c * (1 + 0.35 b) + 0.08 b over the 256 values of a
  // channel, rounded and held to them as the app does.
  function brightnessTable(b) {
    const table = new Uint8ClampedArray(256);
    for (let c = 0; c < 256; c++) table[c] = Math.round((c / 255 * (1 + 0.35 * b) + 0.08 * b) * 255);
    return table;
  }

  // [source], a picture of [item], drawn with [item]'s edit and turns into a
  // JPEG blob. Null when this browser cannot decode it, will not make a canvas
  // that large or cannot run the tone.
  async function drawEdited(source, item) {
    const url = URL.createObjectURL(source);
    const canvases = [];
    const canvasOf = (w, h) => {
      const canvas = document.createElement('canvas');
      canvases.push(canvas);
      canvas.width = w;
      canvas.height = h;
      return canvas;
    };
    try {
      const img = new Image();
      img.src = url;
      await img.decode();
      const nw = img.naturalWidth;
      const nh = img.naturalHeight;
      if (!(nw > 0 && nh > 0)) return null;
      // Rounded down: Safari on a phone refuses a canvas even a pixel over
      // 4096 by 4096.
      const k = Math.min(1, Math.sqrt(EDITED_AREA / (nw * nh)));
      const w = Math.max(1, Math.floor(nw * k));
      const h = Math.max(1, Math.floor(nh * k));
      let picture = img;
      const tone = toneOfItem(item);
      if (tone) {
        picture = canvasOf(w, h);
        const context = picture.getContext('2d');
        context.imageSmoothingQuality = 'high';
        context.drawImage(img, 0, 0, w, h);
        if (!(await toneOnto(context, w, h, tone, originalSideOf(item)))) return null;
      }
      const ed = editOf(item);
      const c = ed ? cropIn(ed, w, h) : { w, h, x: 0, y: 0 };
      const cw = Math.max(1, Math.round(c.w));
      const ch = Math.max(1, Math.round(c.h));
      const turned = item.r % 2 === 1;
      const out = canvasOf(turned ? ch : cw, turned ? cw : ch);
      const context = out.getContext('2d');
      context.imageSmoothingQuality = 'high';
      // As the lightbox draws it: the crop's centre on the canvas's, turned,
      // and the picture straightened about its own centre.
      context.translate(out.width / 2, out.height / 2);
      context.rotate(item.r * Math.PI / 2);
      context.scale(cw / c.w, ch / c.h);
      context.translate(-c.x, -c.y);
      if (ed) context.rotate(ed.a * Math.PI / 180);
      context.drawImage(picture, -w / 2, -h / 2, w, h);
      if (picture !== img) dropCanvas(picture);
      if (ed && ed.b) {
        const table = brightnessTable(ed.b);
        // In strips, so a large picture is not held twice over.
        for (let y = 0; y < out.height; y += 256) {
          const strip = context.getImageData(0, y, out.width, Math.min(256, out.height - y));
          const data = strip.data;
          for (let p = 0; p < data.length; p += 4) {
            data[p] = table[data[p]];
            data[p + 1] = table[data[p + 1]];
            data[p + 2] = table[data[p + 2]];
          }
          context.putImageData(strip, 0, y);
        }
      }
      return await new Promise((resolve) => out.toBlob(resolve, 'image/jpeg', EDITED_QUALITY));
    } catch (_) {
      return null;
    } finally {
      URL.revokeObjectURL(url);
      for (const canvas of canvases) dropCanvas(canvas);
    }
  }

  // [item] as shown, as a JPEG blob: drawn from the original when the link has
  // one this browser decodes, else from the large preview. [onBytes] hears how
  // much of the original is in, [onDrawing] when the drawing starts. Null when
  // it failed or [control] was stopped.
  async function editedJpeg(core, item, i, control, onBytes, onDrawing) {
    if (drawableOriginal(item)) {
      let parts = [];
      let done = 0;
      try {
        for await (const chunk of core.stream(i, control)) {
          parts.push(new Blob([chunk]));
          done += chunk.length;
          onBytes(done / item.size);
        }
      } catch (_) {
        parts = null;
      }
      if (control.stopped) return null;
      if (parts) {
        onDrawing();
        const blob = await drawEdited(new Blob(parts, { type: item.mime }), item);
        if (blob || control.stopped) return blobWithExif(blob, item);
      }
    }
    if (!item.hasL) return null;
    const result = await core.call('preview', { i, slot: 'l' });
    if (result.status !== 'ok' || control.stopped) return null;
    onDrawing();
    return blobWithExif(await drawEdited(new Blob([result.bytes], { type: 'image/jpeg' }), item), item);
  }

  // [item] as shown, as a file named after its own, while the line at the
  // bottom says how far with [text]. Null when the visitor cancelled or it
  // failed, which the line then says.
  async function editedFile(core, item, i, text) {
    const control = {};
    const stop = () => {
      control.stopped = true;
      if (control.cancel) control.cancel();
      say(null);
    };
    say(text(0), stop);
    const blob = await editedJpeg(core, item, i, control,
      (fraction) => { if (!control.stopped) say(text(Math.min(100, Math.floor(fraction * 100))), stop); },
      () => { if (!control.stopped) say(t.applying, stop); });
    if (control.stopped) return null;
    if (!blob) {
      sayBriefly(t.saveFailed);
      return null;
    }
    return new File([blob], editedName(item), { type: 'image/jpeg' });
  }

  // ---- zip: stored, not compressed, written as it comes

  const crcTable = (() => {
    const table = new Uint32Array(256);
    for (let n = 0; n < 256; n++) {
      let c = n;
      for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
      table[n] = c >>> 0;
    }
    return table;
  })();

  function crc32(crc, bytes) {
    let c = ~crc;
    for (let i = 0; i < bytes.length; i++) c = crcTable[(c ^ bytes[i]) & 0xff] ^ (c >>> 8);
    return ~c >>> 0;
  }

  const MAX32 = 0xffffffff;

  class ZipWriter {
    constructor(sink) {
      this.sink = sink;
      this.offset = 0;
      this.entries = [];
      this.names = new Set();
    }

    async put(bytes) {
      await this.sink.write(bytes);
      this.offset += bytes.length;
    }

    uniqueName(name) {
      let candidate = name;
      let n = 2;
      const dot = name.lastIndexOf('.');
      while (this.names.has(candidate.toLowerCase())) {
        candidate = dot > 0 ? name.slice(0, dot) + ' (' + n + ')' + name.slice(dot) : name + ' (' + n + ')';
        n++;
      }
      this.names.add(candidate.toLowerCase());
      return candidate;
    }

    static dosTime(ms) {
      const d = new Date(ms === null || ms === undefined ? Date.now() : ms);
      const year = d.getFullYear();
      if (Number.isNaN(year) || year < 1980 || year > 2107) return [0, 33];
      return [
        (d.getHours() << 11) | (d.getMinutes() << 5) | (d.getSeconds() >> 1),
        ((year - 1980) << 9) | ((d.getMonth() + 1) << 5) | d.getDate(),
      ];
    }

    // [source] yields the file's bytes. The sizes and the check value follow in
    // a data descriptor, since they are only known afterwards. A file of 4 GiB
    // or more needs the zip64 form, which is chosen by what the manifest says.
    async add(name, ms, sizeHint, source) {
      const encoded = new TextEncoder().encode(this.uniqueName(name));
      const [time, date] = ZipWriter.dosTime(ms);
      const big = sizeHint >= MAX32 - 1024 * 1024;
      const headerOffset = this.offset;
      const local = new Uint8Array(30 + encoded.length + (big ? 20 : 0));
      const v = new DataView(local.buffer);
      v.setUint32(0, 0x04034b50, true);
      v.setUint16(4, big ? 45 : 20, true);
      v.setUint16(6, 0x0808, true); // sizes follow, name is UTF-8
      v.setUint16(8, 0, true);
      v.setUint16(10, time, true);
      v.setUint16(12, date, true);
      v.setUint32(14, 0, true);
      v.setUint32(18, big ? MAX32 : 0, true);
      v.setUint32(22, big ? MAX32 : 0, true);
      v.setUint16(26, encoded.length, true);
      v.setUint16(28, big ? 20 : 0, true);
      local.set(encoded, 30);
      if (big) {
        v.setUint16(30 + encoded.length, 1, true);
        v.setUint16(32 + encoded.length, 16, true);
      }
      await this.put(local);

      let crc = 0;
      let size = 0;
      for await (const chunk of source) {
        crc = crc32(crc, chunk);
        size += chunk.length;
        await this.put(chunk);
      }
      if (!big && size >= MAX32) throw new Error('size');

      const descriptor = new Uint8Array(big ? 24 : 16);
      const dv = new DataView(descriptor.buffer);
      dv.setUint32(0, 0x08074b50, true);
      dv.setUint32(4, crc, true);
      if (big) {
        dv.setBigUint64(8, BigInt(size), true);
        dv.setBigUint64(16, BigInt(size), true);
      } else {
        dv.setUint32(8, size, true);
        dv.setUint32(12, size, true);
      }
      await this.put(descriptor);
      this.entries.push({ encoded, time, date, crc, size, headerOffset, big });
    }

    async finish() {
      const start = this.offset;
      for (const e of this.entries) {
        const far = e.headerOffset >= MAX32;
        const wide = e.size >= MAX32;
        const extra = (wide ? 16 : 0) + (far ? 8 : 0);
        const row = new Uint8Array(46 + e.encoded.length + (extra ? 4 + extra : 0));
        const v = new DataView(row.buffer);
        v.setUint32(0, 0x02014b50, true);
        v.setUint16(4, extra ? 45 : 20, true);
        v.setUint16(6, extra ? 45 : 20, true);
        v.setUint16(8, 0x0808, true);
        v.setUint16(10, 0, true);
        v.setUint16(12, e.time, true);
        v.setUint16(14, e.date, true);
        v.setUint32(16, e.crc, true);
        v.setUint32(20, wide ? MAX32 : e.size, true);
        v.setUint32(24, wide ? MAX32 : e.size, true);
        v.setUint16(28, e.encoded.length, true);
        v.setUint16(30, extra ? 4 + extra : 0, true);
        v.setUint32(42, far ? MAX32 : e.headerOffset, true);
        row.set(e.encoded, 46);
        if (extra) {
          let at = 46 + e.encoded.length;
          v.setUint16(at, 1, true);
          v.setUint16(at + 2, extra, true);
          at += 4;
          if (wide) {
            v.setBigUint64(at, BigInt(e.size), true);
            v.setBigUint64(at + 8, BigInt(e.size), true);
            at += 16;
          }
          if (far) v.setBigUint64(at, BigInt(e.headerOffset), true);
        }
        await this.put(row);
      }
      const dirSize = this.offset - start;
      const count = this.entries.length;
      if (start >= MAX32 || dirSize >= MAX32 || count >= 0xffff) {
        const end64 = new Uint8Array(76);
        const v = new DataView(end64.buffer);
        const at = this.offset;
        v.setUint32(0, 0x06064b50, true);
        v.setBigUint64(4, 44n, true);
        v.setUint16(12, 45, true);
        v.setUint16(14, 45, true);
        v.setBigUint64(24, BigInt(count), true);
        v.setBigUint64(32, BigInt(count), true);
        v.setBigUint64(40, BigInt(dirSize), true);
        v.setBigUint64(48, BigInt(start), true);
        v.setUint32(56, 0x07064b50, true);
        v.setBigUint64(64, BigInt(at), true);
        v.setUint32(72, 1, true);
        await this.put(end64);
      }
      const end = new Uint8Array(22);
      const v = new DataView(end.buffer);
      v.setUint32(0, 0x06054b50, true);
      v.setUint16(8, Math.min(count, 0xffff), true);
      v.setUint16(10, Math.min(count, 0xffff), true);
      v.setUint32(12, Math.min(dirSize, MAX32), true);
      v.setUint32(16, Math.min(start, MAX32), true);
      await this.put(end);
    }
  }

  // Each item once, under its section's name when there are several sections.
  // [only] keeps the chosen ones.
  function zipEntries(manifest, only) {
    const named = manifest.sections.filter((s) => s.title).length > 0;
    const items = indexItems(manifest);
    const seen = new Set();
    const out = [];
    for (const section of manifest.sections) {
      const folder = named && section.title ? safeName(section.title, 'album') + '/' : '';
      for (const i of section.items) {
        if (seen.has(i) || (only && !only.has(i))) continue;
        seen.add(i);
        const item = items[i];
        if (!item || (!item.hasO && !item.hasL)) continue;
        const what = saved(item);
        out.push({ i, path: folder + what.name, size: what.size, ms: item.captureMs });
      }
    }
    return out;
  }

  function splitIntoParts(entries) {
    const parts = [];
    let current = [];
    let size = 0;
    for (const entry of entries) {
      const room = entry.size + 256;
      if (current.length > 0 && size + room > BLOB_LIMIT) {
        parts.push(current);
        current = [];
        size = 0;
      }
      current.push(entry);
      size += room;
    }
    if (current.length > 0) parts.push(current);
    return parts;
  }

  async function writeZip(core, manifest, entries, sink, progress) {
    const items = indexItems(manifest);
    const zip = new ZipWriter(sink);
    const control = { stopped: false, cancel: null };
    const stop = () => {
      control.stopped = true;
      if (control.cancel) control.cancel();
    };
    let missing = 0;
    const total = entries.reduce((sum, e) => sum + e.size, 0);
    let bytesDone = 0;
    const fraction = () => total > 0 ? Math.min(1, bytesDone / total) : 0;
    const report = (n) => {
      const text = t.preparing(n + 1, entries.length, Math.floor(fraction() * 100));
      if (progress) progress.show(text, fraction(), stop);
      else say(text, stop);
    };
    for (let n = 0; n < entries.length; n++) {
      if (control.stopped) return { stopped: true };
      const entry = entries[n];
      report(n);
      const item = items[entry.i];
      // A file taken out of the album while this runs is left out. Nothing of it
      // has reached the zip until its first bytes have arrived.
      const source = bytesOf(core, item, entry.i, control);
      const first = await source.next().catch((error) => error);
      if (first instanceof Error) {
        if (first.message === 'gone') {
          missing++;
          continue;
        }
        throw first;
      }
      const counted = (chunk) => {
        bytesDone += chunk.length;
        report(n);
        return chunk;
      };
      const rest = (async function* () {
        if (!first.done) yield counted(first.value);
        for await (const chunk of { [Symbol.asyncIterator]: () => source }) yield counted(chunk);
      })();
      await zip.add(entry.path, entry.ms, entry.size, rest);
    }
    if (control.stopped) return { stopped: true };
    await zip.finish();
    return { stopped: false, missing };
  }

  function zipName(manifest, part) {
    const base = safeName(manifest.title, 'photos');
    return part ? base + ' ' + part + '.zip' : base + '.zip';
  }

  function finished(progress) {
    if (progress) progress.hide();
    say(null);
  }

  async function saveZipToBlob(core, manifest, entries, name, progress) {
    const sink = blobSink();
    try {
      const outcome = await writeZip(core, manifest, entries, sink, progress);
      finished(progress);
      if (outcome.stopped) return;
      hand(sink.finish('application/zip'), name);
      sayBriefly(outcome.missing > 0 ? t.gaveUp + outcome.missing : t.saved);
    } catch (_) {
      finished(progress);
      sayBriefly(t.saveFailed);
    }
  }

  // Returns the row of parts when the zip is too large for this browser.
  async function downloadAll(core, manifest, entries, name, progress) {
    const total = entries.reduce((sum, e) => sum + e.size, 0);
    if (canUseDisk()) {
      let disk;
      try {
        disk = await diskSink(name);
      } catch (error) {
        if (error && error.name === 'AbortError') return null;
        await saveZipToBlob(core, manifest, entries, name, progress);
        return null;
      }
      try {
        const outcome = await writeZip(core, manifest, entries, disk, progress);
        finished(progress);
        if (outcome.stopped) {
          await disk.abort();
          return null;
        }
        await disk.close();
        sayBriefly(outcome.missing > 0 ? t.gaveUp + outcome.missing : t.saved);
      } catch (_) {
        finished(progress);
        await disk.abort().catch(() => {});
        sayBriefly(t.saveFailed);
      }
      return null;
    }
    if (total + entries.length * 256 <= BLOB_LIMIT) {
      await saveZipToBlob(core, manifest, entries, name, progress);
      return null;
    }
    const parts = splitIntoParts(entries);
    const row = el('div', 'parts');
    row.append(el('p', null, t.parts(bytesText(total), parts.length)));
    const base = name.replace(/\.zip$/, '');
    parts.forEach((part, n) => {
      const b = button('btn', t.part(n + 1));
      b.addEventListener('click', async () => {
        b.disabled = true;
        await saveZipToBlob(core, manifest, part, base + ' ' + (n + 1) + '.zip', progress);
        b.disabled = false;
      });
      row.append(b);
    });
    return row;
  }

  // ---- sharing one file, which on a phone is how a photo reaches its gallery

  const canShareFiles = (() => {
    try {
      return typeof navigator.canShare === 'function' && typeof navigator.share === 'function' &&
        navigator.canShare({ files: [new File([new Uint8Array(1)], 'photo.jpg', { type: 'image/jpeg' })] });
    } catch (_) {
      return false;
    }
  })();

  function shareable(file) {
    try {
      return navigator.canShare({ files: [file] });
    } catch (_) {
      return false;
    }
  }

  async function shareFile(file, fallback) {
    try {
      await navigator.share({ files: [file] });
    } catch (error) {
      if (error && error.name === 'AbortError') return;
      if (error && error.name === 'NotAllowedError') {
        // Getting it ready took longer than a browser lets a tap count for.
        say(t.shareReady, () => say(null), {
          label: t.shareNow,
          run: () => {
            say(null);
            navigator.share({ files: [file] }).catch(() => {});
          },
        });
        return;
      }
      fallback();
    }
  }

  // ---- the lightbox

  function lightboxFor(core, thumbs, view) {
    let items = [];
    let order = [];
    const box = document.getElementById('lb');
    const back = el('div', 'lb-back');
    const where = el('span', 'where');
    const closeButton = iconButton('close', t.close, () => close());
    const slideButton = iconButton('play', t.slideshow, () => (playing ? stopSlides() : startSlides()));
    const fullTarget = box;
    const canFull = !!(document.fullscreenEnabled || document.webkitFullscreenEnabled);
    const fullButton = canFull ? iconButton('full', t.fullscreen, () => toggleFull()) : null;
    const shareButton = canShareFiles ? iconButton('share', t.share, () => shareCurrent()) : null;
    const downloadButton = iconButton('down', t.download, () => downloadCurrent());
    const detailsButton = iconButton('info', t.showDetails, () => toggleDetails());
    detailsButton.hidden = true;
    const bar = el('div', 'lb-bar');
    bar.append(closeButton, where, detailsButton, slideButton);
    if (fullButton) bar.append(fullButton);
    if (shareButton) bar.append(shareButton);
    bar.append(downloadButton);
    const stage = el('div', 'stage');
    const track = el('div', 'track');
    let panes = [makePane(), makePane(), makePane()];
    for (const pane of panes) track.append(pane.node);
    const prev = iconButton('prev', t.previous, () => go(-1), 'lb-side prev');
    const next = iconButton('next', t.next, () => go(1), 'lb-side next');
    stage.append(track, prev, next);
    const info = el('div', 'lb-info');
    const panel = el('aside', 'lb-panel');
    panel.hidden = true;
    panel.setAttribute('aria-label', t.details);
    box.append(back, bar, stage, info, panel);
    box.tabIndex = -1;
    const chrome = [bar, info, prev, next, panel];
    // Open or not is kept while the page is open, from one photo to the next.
    let detailsOpen = false;
    const wide = matchMedia('(min-width: 760px)');

    const GAP = 24;
    const large = new Map();
    const originals = new Map();
    let at = -1;
    let opener = null;
    let closing = false;
    let sliding = null;
    let z = { s: 1, x: 0, y: 0 };

    function makePane() {
      const node = el('div', 'pane');
      const zoom = el('div', 'zoom');
      node.append(zoom);
      return { node, zoom, media: null, i: -1, pos: -1, aspect: 1, r: 0, ed: null, frameW: 0, frameH: 0, fitW: 0, fitH: 0, left: 0, top: 0, video: null, original: false };
    }

    const cur = () => panes[1];

    // Each kept picture's promise carries the tone it is drawn with, so one
    // the owner toned otherwise since is fetched again.
    function setItems(nextItems, nextOrder) {
      items = nextItems;
      order = nextOrder;
      for (const i of [...large.keys()]) {
        if (items[i] && large.get(i).tone === toneKey(items[i])) continue;
        const pending = large.get(i);
        large.delete(i);
        pending.then((got) => { if (got) URL.revokeObjectURL(got.url); });
      }
      for (const i of [...originals.keys()]) {
        if (!items[i] || originals.get(i).tone === toneKey(items[i])) continue;
        const pending = originals.get(i);
        originals.delete(i);
        pending.then((url) => { if (url) URL.revokeObjectURL(url); });
      }
    }

    // ---- what each page shows

    function largeOf(i) {
      if (large.has(i)) return large.get(i);
      if (!items[i] || !items[i].hasL) return Promise.resolve(null);
      const item = items[i];
      const promise = core.call('preview', { i, slot: 'l' }).then(async (result) => {
        if (result.status !== 'ok') {
          large.delete(i);
          return null;
        }
        const blob = new Blob([result.bytes], { type: 'image/jpeg' });
        return { url: await previewUrl(blob, item), blob };
      });
      promise.tone = toneKey(item);
      large.set(i, promise);
      while (large.size > LARGE_KEPT) {
        const [oldest, pending] = large.entries().next().value;
        if (oldest === i) break;
        large.delete(oldest);
        pending.then((got) => { if (got) setTimeout(() => URL.revokeObjectURL(got.url), 2000); });
      }
      return promise;
    }

    function aspectRaw(item) {
      return shownAspect(item, editOf(item), item.w, item.h);
    }

    function layout(pane) {
      const W = stage.clientWidth;
      const H = stage.clientHeight;
      const a = pane.aspect > 0 ? pane.aspect : 1;
      const w = Math.max(1, Math.min(W, H * a));
      const h = w / a;
      pane.fitW = w;
      pane.fitH = h;
      pane.left = (W - w) / 2;
      pane.top = (H - h) / 2;
      Object.assign(pane.zoom.style, { width: w + 'px', height: h + 'px', left: pane.left + 'px', top: pane.top + 'px' });
      sizeMedia(pane);
    }

    // A turned photo is drawn turned inside the box it fills once turned. An
    // edited one is drawn larger, so its crop fills the box, which clips it.
    function sizeMedia(pane) {
      const node = pane.media;
      if (!node) return;
      const turned = pane.r % 2 === 1;
      const w = turned ? pane.fitH : pane.fitW;
      const h = turned ? pane.fitW : pane.fitH;
      const ed = pane.ed;
      pane.zoom.style.overflow = ed ? 'hidden' : '';
      if (!ed) {
        Object.assign(node.style, {
          width: w + 'px',
          height: h + 'px',
          left: (pane.fitW - w) / 2 + 'px',
          top: (pane.fitH - h) / 2 + 'px',
          transform: pane.r ? 'rotate(' + pane.r * 90 + 'deg)' : '',
          filter: '',
        });
        return;
      }
      const c = cropIn(ed, pane.frameW, pane.frameH);
      const k = Math.max(w / c.w, h / c.h);
      const nw = pane.frameW * k;
      const nh = pane.frameH * k;
      Object.assign(node.style, {
        width: nw + 'px',
        height: nh + 'px',
        left: (pane.fitW - nw) / 2 + 'px',
        top: (pane.fitH - nh) / 2 + 'px',
        transform: 'rotate(' + pane.r * 90 + 'deg) translate(' + -c.x * k + 'px, ' + -c.y * k + 'px) rotate(' + ed.a + 'deg)',
        filter: brightnessOf(ed),
      });
    }

    function learnAspect(pane, w, h) {
      if (!(w > 0) || !(h > 0)) return;
      if (pane.ed) {
        pane.frameW = w;
        pane.frameH = h;
      }
      const a = shownAspect(pane, pane.ed, w, h);
      if (Math.abs(a - pane.aspect) / a < 0.01) return;
      pane.aspect = a;
      layout(pane);
      if (pane === cur()) clampZoom(), applyZoom(false);
    }

    function fill(pane, pos) {
      if (pane.video) dropVideo(pane);
      pane.pos = pos;
      pane.zoom.replaceChildren();
      for (const extra of pane.node.querySelectorAll('.play')) extra.remove();
      Object.assign(pane.zoom.style, { transform: '', clipPath: '', transition: 'none' });
      pane.media = null;
      pane.original = false;
      if (pos < 0 || pos >= order.length) {
        pane.i = -1;
        return;
      }
      const i = order[pos];
      const item = items[i];
      pane.i = i;
      pane.r = item.r;
      pane.ed = editOf(item);
      pane.frameW = item.w;
      pane.frameH = item.h;
      pane.aspect = aspectRaw(item) || 1;
      const img = el('img');
      img.alt = altOf(item);
      img.draggable = false;
      img.decoding = 'async';
      img.addEventListener('load', () => {
        if (pane.media === img) learnAspect(pane, img.naturalWidth, img.naturalHeight);
      });
      const small = thumbs.urlOf(i);
      if (small) img.src = small;
      pane.media = img;
      pane.zoom.append(img);
      layout(pane);
      if (originals.has(i)) {
        originals.get(i).then((url) => {
          if (url && pane.i === i && pane.media === img) {
            img.src = url;
            pane.original = true;
          }
        });
      } else {
        largeOf(i).then((got) => {
          if (got && pane.i === i && pane.media === img && !pane.original) img.src = got.url;
        });
      }
      if (item.kind === 'video' && item.hasO) {
        const play = el('button', 'play');
        play.type = 'button';
        play.setAttribute('aria-label', t.play);
        play.addEventListener('click', () => playVideo(pane));
        pane.node.append(play);
      }
    }

    function positionPanes() {
      const W = stage.clientWidth + GAP;
      panes.forEach((pane, k) => {
        pane.node.style.transform = 'translateX(' + (k - 1) * W + 'px)';
        pane.node.setAttribute('aria-hidden', k === 1 ? 'false' : 'true');
      });
      track.style.transition = 'none';
      track.style.transform = '';
    }

    function setInfo(item, extra) {
      info.replaceChildren();
      if (!item) return;
      const line = [dateText(item.captureMs), item.fileName].filter(Boolean).join('  ·  ');
      if (line) info.append(el('div', 'name', line));
      if (item.caption) info.append(el('div', 'caption', item.caption));
      if (extra) info.append(el('div', 'note', extra));
    }

    function describe() {
      const item = items[order[at]];
      where.textContent = (at + 1) + ' / ' + order.length;
      prev.style.visibility = at > 0 ? 'visible' : 'hidden';
      next.style.visibility = at < order.length - 1 ? 'visible' : 'hidden';
      const savable = item && (item.hasO || item.hasL);
      closeMenu(false);
      const edited = showsEdited(item);
      for (const b of [downloadButton, shareButton]) {
        if (!b) continue;
        b.disabled = !savable;
        if (edited) {
          b.setAttribute('aria-haspopup', 'menu');
          b.setAttribute('aria-expanded', 'false');
        } else {
          b.removeAttribute('aria-haspopup');
          b.removeAttribute('aria-expanded');
        }
      }
      box.setAttribute('aria-label', altOf(item));
      if (item.kind === 'video') setInfo(item, item.hasO ? null : t.videoNote);
      else setInfo(item, item.hasL || item.hasS ? null : t.noPicture);
      const allowed = view.manifest.details === true;
      detailsButton.hidden = !allowed;
      if (!allowed && detailsOpen) {
        detailsOpen = false;
        showDetails();
      } else if (detailsOpen) {
        fillDetails(item);
      }
    }

    // ---- details: a side panel on a wide window, a sheet from the bottom on a
    // narrow one. The side panel takes its width from the stage, so the photo
    // fits beside it; the sheet lies over the photo.

    function toggleDetails() {
      if (view.manifest.details !== true) return;
      detailsOpen = !detailsOpen;
      showDetails();
    }

    function showDetails() {
      panel.hidden = !detailsOpen;
      setIcon(detailsButton, 'info', detailsOpen ? t.hideDetails : t.showDetails);
      detailsButton.setAttribute('aria-pressed', detailsOpen ? 'true' : 'false');
      if (detailsOpen) fillDetails(items[order[at]]);
      sideMode();
    }

    // Whether the panel sits beside the photo, and the photo laid out again
    // when that changed.
    function sideMode() {
      const side = detailsOpen && wide.matches;
      if (box.classList.contains('with-panel') === side) return;
      box.classList.toggle('with-panel', side);
      if (box.hidden) return;
      for (const pane of panes) layout(pane);
      positionPanes();
      clampZoom();
      applyZoom(false);
    }

    function fillDetails(item) {
      panel.replaceChildren();
      if (!item) return;
      const head = el('div', 'lbp-head');
      head.append(el('h2', null, t.details), iconButton('close', t.hideDetails, () => toggleDetails(), 'lbp-close'));
      panel.append(head);
      const rows = detailRows(item);
      if (rows.length === 0) panel.append(el('p', 'lbp-none', t.noDetails));
      for (const [name, line, second, kind] of rows) {
        const row = el('div', 'lbp-row' + (kind ? ' ' + kind : ''));
        const text = el('div', 'lbp-text');
        text.append(el('div', 'lbp-line', line));
        if (second) text.append(el('div', 'lbp-sub', second));
        row.append(icon(name), text);
        panel.append(row);
      }
    }

    function place() {
      z = { s: 1, x: 0, y: 0 };
      stage.classList.remove('zoomed');
      fill(panes[0], at - 1);
      fill(panes[1], at);
      fill(panes[2], at + 1);
      positionPanes();
      describe();
    }

    // ---- turning pages

    function finishSlide() {
      if (sliding) sliding();
    }

    function go(delta, fromDrag) {
      finishSlide();
      const to = at + delta;
      if (to < 0 || to >= order.length) {
        springTrack();
        return false;
      }
      if (Math.abs(delta) !== 1 || still()) {
        at = to;
        place();
        return true;
      }
      resetZoom(false);
      if (cur().video) dropVideo(cur());
      const W = stage.clientWidth + GAP;
      const ms = fromDrag ? 220 : 300;
      let done = false;
      sliding = () => {
        if (done) return;
        done = true;
        sliding = null;
        at = to;
        if (delta > 0) {
          panes = [panes[1], panes[2], panes[0]];
          fill(panes[2], at + 1);
        } else {
          panes = [panes[2], panes[0], panes[1]];
          fill(panes[0], at - 1);
        }
        positionPanes();
        describe();
      };
      glide(track, { transform: 'translateX(' + -delta * W + 'px)' }, ms, () => sliding && sliding());
      return true;
    }

    function goTo(pos) {
      if (pos === at || pos < 0 || pos >= order.length) return;
      if (Math.abs(pos - at) === 1) go(pos - at);
      else {
        finishSlide();
        at = pos;
        place();
      }
    }

    function springTrack() {
      glide(track, { transform: '' }, 200);
    }

    // ---- zoom

    function canZoom() {
      const pane = cur();
      const item = items[pane.i];
      return !!item && item.kind === 'image' && !!pane.media && pane.media.tagName === 'IMG';
    }

    function clampZoom() {
      const pane = cur();
      const mx = Math.max(0, (pane.fitW * z.s - stage.clientWidth) / 2);
      const my = Math.max(0, (pane.fitH * z.s - stage.clientHeight) / 2);
      z.x = Math.min(mx, Math.max(-mx, z.x));
      z.y = Math.min(my, Math.max(-my, z.y));
    }

    function applyZoom(animate) {
      const zoom = cur().zoom;
      const rest = z.s === 1 && z.x === 0 && z.y === 0;
      const transform = rest ? '' : 'translate(' + z.x + 'px, ' + z.y + 'px) scale(' + z.s + ')';
      if (animate) glide(zoom, { transform }, 220);
      else {
        zoom.style.transition = 'none';
        zoom.style.transform = transform;
      }
      stage.classList.toggle('zoomed', z.s > 1.01);
      if (z.s > 1.01) wantOriginal();
    }

    function resetZoom(animate) {
      z = { s: 1, x: 0, y: 0 };
      applyZoom(animate);
    }

    function zoomTo(scale, cx, cy, animate) {
      const r = stage.getBoundingClientRect();
      const ox = cx - (r.left + r.width / 2);
      const oy = cy - (r.top + r.height / 2);
      const s = Math.min(MAX_ZOOM, Math.max(1, scale));
      const lx = (ox - z.x) / z.s;
      const ly = (oy - z.y) / z.s;
      z = s === 1 ? { s: 1, x: 0, y: 0 } : { s, x: ox - s * lx, y: oy - s * ly };
      clampZoom();
      applyZoom(animate);
    }

    function toggleZoomAt(x, y) {
      if (!canZoom()) return;
      stopSlides();
      if (z.s > 1.01) resetZoom(true);
      else zoomTo(2.5, x, y, true);
    }

    // Past what the 1600 px preview holds, the original takes its place when the
    // link has it and it is a picture this browser can draw.
    function wantOriginal() {
      const pane = cur();
      const i = pane.i;
      const item = items[i];
      if (!item || pane.original || !drawableOriginal(item)) return;
      const img = pane.media;
      const natural = Math.max(img.naturalWidth || 0, img.naturalHeight || 0);
      const shown = Math.max(pane.fitW, pane.fitH) * z.s * (window.devicePixelRatio || 1);
      if (!(natural > 0) || shown <= natural * 1.05) return;
      if (!originals.has(i)) {
        const promise = (async () => {
          const parts = [];
          try {
            for await (const chunk of core.stream(i)) parts.push(new Blob([chunk]));
          } catch (_) {
            return null;
          }
          const url = URL.createObjectURL(new Blob(parts, { type: item.mime }));
          const probe = new Image();
          probe.src = url;
          try {
            await probe.decode();
          } catch (_) {
            URL.revokeObjectURL(url);
            return null;
          }
          const tone = toneOfItem(item);
          if (!tone) return url;
          const clear = /^image\/(png|gif|webp)$/i.test(item.mime);
          const toned = await tonedUrl(probe, tone, tonedOriginalSide(), clear ? 'image/png' : 'image/jpeg',
            originalSideOf(item));
          if (!toned) return url;
          URL.revokeObjectURL(url);
          return toned;
        })();
        promise.tone = toneKey(item);
        originals.set(i, promise);
        while (originals.size > ORIGINALS_KEPT) {
          const [oldest, old] = originals.entries().next().value;
          originals.delete(oldest);
          old.then((url) => { if (url) setTimeout(() => URL.revokeObjectURL(url), 2000); });
        }
      }
      originals.get(i).then((url) => {
        if (!url) {
          pane.original = true;
          return;
        }
        if (pane.i === i && pane.media === img) {
          img.src = url;
          pane.original = true;
        }
      });
    }

    // ---- fingers, mouse and wheel

    const pointers = new Map();
    let gesture = null;
    let lastTap = null;
    let lastPointer = 'mouse';

    function velocity(samples) {
      if (samples.length < 2) return { x: 0, y: 0 };
      const a = samples[0];
      const b = samples[samples.length - 1];
      const dt = Math.max(1, b.t - a.t);
      return { x: (b.x - a.x) / dt, y: (b.y - a.y) / dt };
    }

    function onControls(event) {
      const video = event.target.closest && event.target.closest('video');
      if (!video) return false;
      return event.clientY > video.getBoundingClientRect().bottom - 72;
    }

    stage.addEventListener('pointerdown', (event) => {
      lastPointer = event.pointerType;
      if (closing || (event.pointerType === 'mouse' && event.button !== 0)) return;
      if (event.target.closest('button') || onControls(event)) return;
      stopSlides();
      pointers.set(event.pointerId, { x: event.clientX, y: event.clientY });
      if (pointers.size === 2 && canZoom()) {
        const [a, b] = [...pointers.values()];
        gesture = {
          kind: 'pinch',
          d0: Math.max(10, Math.hypot(a.x - b.x, a.y - b.y)),
          m0: { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 },
          z0: Object.assign({}, z),
        };
        springTrack();
        for (const id of pointers.keys()) {
          try { stage.setPointerCapture(id); } catch (_) { /* gone already */ }
        }
        return;
      }
      if (pointers.size > 1) return;
      gesture = {
        kind: 'pending',
        id: event.pointerId,
        type: event.pointerType,
        x0: event.clientX,
        y0: event.clientY,
        z0: Object.assign({}, z),
        samples: [{ t: event.timeStamp, x: event.clientX, y: event.clientY }],
      };
    });

    stage.addEventListener('pointermove', (event) => {
      const point = pointers.get(event.pointerId);
      if (!point || !gesture) return;
      point.x = event.clientX;
      point.y = event.clientY;
      if (gesture.kind === 'pinch') {
        if (pointers.size < 2) return;
        const [a, b] = [...pointers.values()];
        const d = Math.hypot(a.x - b.x, a.y - b.y);
        const m = { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 };
        const r = stage.getBoundingClientRect();
        const cx = r.left + r.width / 2;
        const cy = r.top + r.height / 2;
        const g = gesture;
        const s = Math.min(MAX_ZOOM * 1.25, Math.max(0.7, g.z0.s * d / g.d0));
        const lx = (g.m0.x - cx - g.z0.x) / g.z0.s;
        const ly = (g.m0.y - cy - g.z0.y) / g.z0.s;
        z = { s, x: m.x - cx - s * lx, y: m.y - cy - s * ly };
        applyZoom(false);
        return;
      }
      if (event.pointerId !== gesture.id) return;
      const dx = event.clientX - gesture.x0;
      const dy = event.clientY - gesture.y0;
      gesture.samples.push({ t: event.timeStamp, x: event.clientX, y: event.clientY });
      while (gesture.samples.length > 2 && event.timeStamp - gesture.samples[0].t > 100) gesture.samples.shift();
      if (gesture.kind === 'pending') {
        if (Math.hypot(dx, dy) < 8) return;
        if (z.s > 1.01) gesture.kind = 'pan';
        else if (Math.abs(dx) > Math.abs(dy)) gesture.kind = 'page';
        else if (dy > 0 && gesture.type !== 'mouse') gesture.kind = 'dismiss';
        else gesture.kind = 'none';
        if (gesture.kind === 'none') return;
        finishSlide();
        try { stage.setPointerCapture(event.pointerId); } catch (_) { /* gone already */ }
      }
      if (gesture.kind === 'pan') {
        z = { s: z.s, x: gesture.z0.x + dx, y: gesture.z0.y + dy };
        clampZoom();
        applyZoom(false);
      } else if (gesture.kind === 'page') {
        const edge = (at === 0 && dx > 0) || (at === order.length - 1 && dx < 0);
        track.style.transition = 'none';
        track.style.transform = 'translateX(' + (edge ? dx * 0.3 : dx) + 'px)';
      } else if (gesture.kind === 'dismiss') {
        pull(dx, dy);
      }
    });

    function ended(event) {
      if (!pointers.has(event.pointerId)) return;
      pointers.delete(event.pointerId);
      const g = gesture;
      if (!g) return;
      if (g.kind === 'pinch') {
        if (pointers.size === 1) {
          const [id, point] = [...pointers.entries()][0];
          gesture = { kind: 'pan', id, type: event.pointerType, x0: point.x, y0: point.y, z0: Object.assign({}, z), samples: [] };
        }
        if (z.s < 1) resetZoom(true);
        else {
          if (z.s > MAX_ZOOM) zoomTo(MAX_ZOOM, g.m0.x, g.m0.y, true);
          clampZoom();
          applyZoom(true);
        }
        if (pointers.size === 0) gesture = null;
        return;
      }
      if (event.pointerId !== g.id) return;
      gesture = null;
      const cancelled = event.type === 'pointercancel';
      const dx = event.clientX - g.x0;
      const dy = event.clientY - g.y0;
      const v = velocity(g.samples);
      if (g.kind === 'pending') {
        if (!cancelled && g.type !== 'mouse') tapped(event);
      } else if (g.kind === 'page') {
        const far = Math.abs(dx) > stage.clientWidth * 0.2 || Math.abs(v.x) > 0.45;
        const direction = Math.abs(dx) > 4 ? Math.sign(dx) : Math.sign(v.x);
        if (!cancelled && far && direction !== 0 && Math.sign(v.x || dx) === direction) go(direction < 0 ? 1 : -1, true);
        else springTrack();
      } else if (g.kind === 'dismiss') {
        if (!cancelled && (dy > 120 || v.y > 0.8)) close();
        else springBack();
      }
    }
    stage.addEventListener('pointerup', ended);
    stage.addEventListener('pointercancel', ended);

    function tapped(event) {
      const now = event.timeStamp;
      if (lastTap && now - lastTap.t < 320 && Math.hypot(event.clientX - lastTap.x, event.clientY - lastTap.y) < 30) {
        lastTap = null;
        toggleZoomAt(event.clientX, event.clientY);
        return;
      }
      lastTap = { t: now, x: event.clientX, y: event.clientY };
    }

    stage.addEventListener('dblclick', (event) => {
      if (lastPointer !== 'mouse' || event.target.closest('button, video')) return;
      toggleZoomAt(event.clientX, event.clientY);
    });

    stage.addEventListener('wheel', (event) => {
      if (!canZoom()) return;
      event.preventDefault();
      stopSlides();
      let dy = event.deltaY;
      if (event.deltaMode === 1) dy *= 16;
      else if (event.deltaMode === 2) dy *= 400;
      zoomTo(z.s * Math.exp(-dy * (event.ctrlKey ? 0.01 : 0.0025)), event.clientX, event.clientY, false);
    }, { passive: false });

    // Safari on a Mac reports a trackpad pinch as gesture events, not as wheel.
    let gestureStart = 1;
    box.addEventListener('gesturestart', (event) => {
      event.preventDefault();
      gestureStart = z.s;
    });
    box.addEventListener('gesturechange', (event) => {
      event.preventDefault();
      if (!touch && canZoom()) zoomTo(gestureStart * event.scale, event.clientX, event.clientY, false);
    });
    box.addEventListener('gestureend', (event) => event.preventDefault());

    // ---- swipe down to close, on a touch screen

    function fadeChrome(alpha, ms) {
      if (ms) {
        glide(back, { opacity: String(alpha) }, ms);
        for (const node of chrome) glide(node, { opacity: String(alpha) }, ms);
      } else {
        back.style.transition = 'none';
        back.style.opacity = String(alpha);
        for (const node of chrome) {
          node.style.transition = 'none';
          node.style.opacity = String(alpha);
        }
      }
    }

    function pull(dx, dy) {
      const H = stage.clientHeight;
      const down = Math.max(0, dy);
      const s = 1 - Math.min(0.2, down / H * 0.5);
      const zoom = cur().zoom;
      zoom.style.transition = 'none';
      zoom.style.transform = 'translate(' + dx * 0.5 + 'px, ' + down + 'px) scale(' + s + ')';
      fadeChrome(Math.max(0.15, 1 - down / (H * 0.55)), 0);
    }

    function springBack() {
      glide(cur().zoom, { transform: '' }, 220);
      fadeChrome(1, 220);
    }

    // ---- opening and closing, the photo growing from its tile and back

    function fitRect(pane) {
      const r = stage.getBoundingClientRect();
      return { left: r.left + pane.left, top: r.top + pane.top, w: pane.fitW, h: pane.fitH };
    }

    // The transform and clip that make the fitted photo cover [tile] as the tile
    // crops it.
    function towards(pane, tile) {
      const fit = fitRect(pane);
      const s = Math.max(tile.width / fit.w, tile.height / fit.h);
      const dx = tile.left + tile.width / 2 - (fit.left + fit.w / 2);
      const dy = tile.top + tile.height / 2 - (fit.top + fit.h / 2);
      const ix = Math.max(0, (fit.w - tile.width / s) / 2);
      const iy = Math.max(0, (fit.h - tile.height / s) / 2);
      return {
        transform: 'translate(' + dx + 'px, ' + dy + 'px) scale(' + s + ')',
        clipPath: 'inset(' + iy + 'px ' + ix + 'px round ' + 3 / s + 'px)',
      };
    }

    function onScreen(rect) {
      return rect.width > 0 && rect.bottom > 0 && rect.top < window.innerHeight && rect.right > 0 && rect.left < window.innerWidth;
    }

    function open(i, from) {
      if (closing) finishClose();
      at = order.indexOf(i);
      if (at < 0) return;
      opener = from;
      box.hidden = false;
      sideMode();
      document.body.style.overflow = 'hidden';
      root.inert = true;
      history.pushState({ lightbox: true }, '');
      place();
      box.focus({ preventScroll: true });
      const rect = from && from.getBoundingClientRect();
      if (still() || !rect || !onScreen(rect)) {
        fadeChrome(1, 0);
        return;
      }
      const pane = cur();
      const start = towards(pane, rect);
      pane.zoom.style.transition = 'none';
      Object.assign(pane.zoom.style, start);
      fadeChrome(0, 0);
      glide(pane.zoom, { transform: 'translate(0px, 0px) scale(1)', clipPath: 'inset(0px 0px round 0px)' }, 300, () => {
        if (pane.i === order[at] && z.s === 1) Object.assign(pane.zoom.style, { transition: 'none', transform: '', clipPath: '' });
      });
      fadeChrome(1, 300);
    }

    function hide() {
      if (box.hidden || closing) return;
      closeMenu(false);
      stopSlides();
      if (fullscreenElement() === fullTarget) leaveFull();
      finishSlide();
      closing = true;
      const pane = cur();
      const tile = view.tileOf(order[at]);
      if (tile) tile.scrollIntoView({ block: 'nearest' });
      const rect = tile && tile.getBoundingClientRect();
      if (still() || !rect || !onScreen(rect) || pane.i < 0) {
        finishClose();
        return;
      }
      glide(pane.zoom, towards(pane, rect), 260, finishClose);
      fadeChrome(0, 260);
    }

    function finishClose() {
      if (!closing) return;
      closing = false;
      for (const pane of panes) fill(pane, -1);
      box.hidden = true;
      document.body.style.overflow = '';
      root.inert = false;
      fadeChrome(1, 0);
      const tile = at >= 0 ? view.tileOf(order[at]) : null;
      at = -1;
      const focus = tile || (opener && opener.isConnected ? opener : null);
      if (focus) focus.focus({ preventScroll: true });
      opener = null;
      view.afterLightbox();
    }

    function close() {
      // Goes through the history, so the phone's back button and this one agree.
      if (history.state && history.state.lightbox) history.back();
      else hide();
    }

    window.addEventListener('popstate', () => {
      if (!box.hidden) hide();
    });

    window.addEventListener('resize', () => {
      if (box.hidden) return;
      closeMenu(false);
      sideMode();
      for (const pane of panes) layout(pane);
      positionPanes();
      clampZoom();
      applyZoom(false);
    });

    // ---- video

    function dropVideo(pane) {
      const video = pane.video;
      if (!video) return;
      pane.video = null;
      if (video.control && video.control.cancel) video.control.cancel();
      if (video.node) {
        video.node.pause();
        video.node.removeAttribute('src');
        video.node.load();
      }
      if (video.url) URL.revokeObjectURL(video.url);
    }

    const videoMime = (item) => (item.mime || '').startsWith('video/') ? item.mime : 'video/mp4';

    function showVideo(pane, item, src, onFail) {
      const node = el('video');
      node.controls = true;
      node.autoplay = true;
      node.playsInline = true;
      node.preload = 'auto';
      const poster = pane.media && pane.media.tagName === 'IMG' ? pane.media.src : '';
      if (poster) node.poster = poster;
      node.addEventListener('loadedmetadata', () => learnAspect(pane, node.videoWidth, node.videoHeight));
      node.addEventListener('error', () => onFail(node));
      node.src = src;
      pane.media = node;
      pane.zoom.replaceChildren(node);
      for (const extra of pane.node.querySelectorAll('.play')) extra.remove();
      sizeMedia(pane);
      if (pane === cur()) setInfo(item);
      return node;
    }

    function playVideo(pane) {
      const i = pane.i;
      const item = items[i];
      if (!item || !item.hasO) return;
      stopSlides();
      resetZoom(false);
      if (item.ranged && streaming.usable()) {
        // Plays while it loads: the service worker asks this page for each range.
        streaming.watch(i);
        const video = { node: null, url: null, control: null };
        pane.video = video;
        video.node = showVideo(pane, item, streaming.url(i), () => {
          if (pane.video !== video) return;
          // A range this page could not answer means the network or the file,
          // and the whole file may still play; a format the browser does not
          // know would not play either way.
          if (streaming.failed(i)) loadWhole(pane, i, item);
          else setInfo(item, t.cantPlay);
        });
        return;
      }
      loadWhole(pane, i, item);
    }

    async function loadWhole(pane, i, item) {
      if (pane.video) dropVideo(pane);
      if (item.size > BLOB_LIMIT) return setInfo(item, t.videoTooLarge);
      const control = {};
      const video = { node: null, url: null, control };
      pane.video = video;
      const parts = [];
      let done = 0;
      const tell = (text) => { if (pane === cur() && pane.video === video) setInfo(item, text); };
      tell(t.loadingVideo(0));
      try {
        for await (const chunk of core.stream(i, control)) {
          if (pane.video !== video) return;
          parts.push(new Blob([chunk]));
          done += chunk.length;
          if (item.size > 0) tell(t.loadingVideo(Math.min(100, Math.floor(done / item.size * 100))));
        }
      } catch (_) {
        return tell(t.saveFailed);
      }
      if (pane.video !== video) return;
      video.control = null;
      video.url = URL.createObjectURL(new Blob(parts, { type: videoMime(item) }));
      video.node = showVideo(pane, item, video.url, () => tell(t.cantPlay));
    }

    // ---- which picture an edited photo's Download and Share hand over: the
    // one shown here or the file as the owner sent it

    let menu = null;

    // The focus goes back to the menu's button when asked, and whenever it
    // was in the menu, so turning the page from there does not drop it.
    function closeMenu(refocus) {
      if (!menu) return;
      const { node, anchor, away } = menu;
      menu = null;
      const inside = node.contains(document.activeElement);
      node.remove();
      document.removeEventListener('pointerdown', away, true);
      anchor.setAttribute('aria-expanded', 'false');
      if (refocus || inside) anchor.focus();
    }

    // A list of [choices], each a label and what it runs, under [anchor]. A
    // second press on [anchor] closes it, as do Escape and a press elsewhere;
    // Tab closes it and goes on from [anchor].
    function choose(anchor, choices) {
      const again = menu && menu.anchor === anchor;
      closeMenu(false);
      if (again) return;
      stopSlides();
      const node = el('div', 'lb-menu');
      node.setAttribute('role', 'menu');
      node.setAttribute('aria-label', anchor.getAttribute('aria-label'));
      const entries = choices.map(([label, run]) => {
        const entry = button('lb-menu-item', label, () => {
          closeMenu(true);
          run();
        });
        entry.setAttribute('role', 'menuitem');
        entry.tabIndex = -1;
        return entry;
      });
      node.append(...entries);
      node.addEventListener('keydown', (event) => {
        const key = event.key;
        if (key === 'ArrowDown' || key === 'ArrowUp') cycle(entries, key === 'ArrowUp');
        else if (key === 'Home') entries[0].focus();
        else if (key === 'End') entries[entries.length - 1].focus();
        else if (key === 'Escape') closeMenu(true);
        else if (key === 'Tab') return closeMenu(true);
        else return;
        event.preventDefault();
      });
      const away = (event) => {
        if (!node.contains(event.target) && !anchor.contains(event.target)) closeMenu(false);
      };
      document.addEventListener('pointerdown', away, true);
      const frame = box.getBoundingClientRect();
      const spot = anchor.getBoundingClientRect();
      node.style.top = Math.round(spot.bottom - frame.top + 4) + 'px';
      node.style.right = Math.max(8, Math.round(frame.right - spot.right)) + 'px';
      box.append(node);
      anchor.setAttribute('aria-expanded', 'true');
      menu = { node, anchor, away };
      entries[0].focus();
    }

    // ---- saving and sharing the one on screen

    function downloadCurrent() {
      const i = order[at];
      const item = items[i];
      if (!showsEdited(item)) return downloadOne(core, item, i);
      choose(downloadButton, [
        [t.edited, async () => {
          const file = await editedFile(core, item, i, t.saving);
          if (!file) return;
          hand(file, file.name);
          sayBriefly(t.saved);
        }],
        [t.original, () => downloadOne(core, item, i)],
      ]);
    }

    function shareCurrent() {
      const i = order[at];
      const item = items[i];
      if (!item || (!item.hasO && !item.hasL)) return;
      stopSlides();
      if (!showsEdited(item)) return shareStored(i);
      choose(shareButton, [
        [t.edited, async () => {
          const file = await editedFile(core, item, i, t.getting);
          if (!file) return;
          say(null);
          const fallback = () => {
            hand(file, file.name);
            sayBriefly(t.saved);
          };
          if (!shareable(file)) return fallback();
          shareFile(file, fallback);
        }],
        [t.original, () => shareStored(i)],
      ]);
    }

    // [i]'s file as the link holds it: the original when it is small enough to
    // share, else the large preview.
    async function shareStored(i) {
      const item = items[i];
      const fallback = () => downloadOne(core, item, i);
      const originalType = item.mime && /^[a-z]+\/[A-Za-z0-9.+-]+$/.test(item.mime) ? item.mime : '';
      const originalName = safeName(item.fileName, 'file');
      const useOriginal = item.hasO && item.size > 0 && item.size <= SHARE_LIMIT &&
        shareable(new File([], originalName, { type: originalType }));
      if (!useOriginal) {
        if (!item.hasL) return fallback();
        const got = await largeOf(i);
        if (!got) return sayBriefly(t.saveFailed);
        const file = new File([await blobWithExif(got.blob, item)], previewName(item.fileName), { type: 'image/jpeg' });
        if (!shareable(file)) return fallback();
        return shareFile(file, fallback);
      }
      const control = {};
      let stopped = false;
      const stop = () => {
        stopped = true;
        if (control.cancel) control.cancel();
        say(null);
      };
      say(t.getting(0), stop);
      const parts = [];
      let done = 0;
      try {
        for await (const chunk of core.stream(i, control)) {
          parts.push(new Blob([chunk]));
          done += chunk.length;
          if (!stopped) say(t.getting(Math.min(100, Math.floor(done / item.size * 100))), stop);
        }
      } catch (_) {
        return sayBriefly(t.saveFailed);
      }
      if (stopped) return;
      say(null);
      shareFile(new File(parts, originalName, { type: originalType }), fallback);
    }

    // ---- slideshow

    let playing = false;
    let slideTimer = 0;
    let wakeLock = null;

    function lockScreen() {
      if (!playing || !navigator.wakeLock || document.hidden) return;
      navigator.wakeLock.request('screen').then((lock) => {
        if (!playing) lock.release().catch(() => {});
        else wakeLock = lock;
      }, () => {});
    }

    function startSlides() {
      if (order.length < 2) return;
      playing = true;
      setIcon(slideButton, 'pause', t.pauseSlideshow);
      lockScreen();
      tick();
    }

    function tick() {
      clearTimeout(slideTimer);
      slideTimer = setTimeout(() => {
        if (!playing || box.hidden) return;
        if (at >= order.length - 1) goTo(0);
        else go(1);
        tick();
      }, SLIDE_MS);
    }

    function stopSlides() {
      if (!playing) return;
      playing = false;
      clearTimeout(slideTimer);
      setIcon(slideButton, 'play', t.slideshow);
      if (wakeLock) wakeLock.release().catch(() => {});
      wakeLock = null;
    }

    document.addEventListener('visibilitychange', () => {
      if (!document.hidden) lockScreen();
    });

    // ---- full screen

    function fullscreenElement() {
      return document.fullscreenElement || document.webkitFullscreenElement || null;
    }

    function leaveFull() {
      const leave = document.exitFullscreen || document.webkitExitFullscreen;
      if (leave) Promise.resolve(leave.call(document)).catch(() => {});
    }

    function toggleFull() {
      if (!fullButton) return;
      if (fullscreenElement()) return leaveFull();
      const enter = fullTarget.requestFullscreen || fullTarget.webkitRequestFullscreen;
      if (enter) Promise.resolve(enter.call(fullTarget)).catch(() => {});
    }

    const onFullChange = () => {
      if (!fullButton) return;
      const on = fullscreenElement() === fullTarget;
      setIcon(fullButton, on ? 'unfull' : 'full', on ? t.exitFullscreen : t.fullscreen);
      setTimeout(() => {
        if (box.hidden) return;
        for (const pane of panes) layout(pane);
        positionPanes();
      }, 60);
    };
    document.addEventListener('fullscreenchange', onFullChange);
    document.addEventListener('webkitfullscreenchange', onFullChange);

    // ---- keys and focus

    function focusables() {
      return [...box.querySelectorAll('button, video')].filter((node) =>
        !node.disabled && node.offsetParent !== null && getComputedStyle(node).visibility !== 'hidden' &&
        !node.closest('[aria-hidden="true"]'));
    }

    document.addEventListener('keydown', (event) => {
      if (box.hidden || closing || event.defaultPrevented) return;
      if (event.key === 'Tab') {
        const list = focusables();
        if (list.length === 0) {
          event.preventDefault();
          box.focus();
          return;
        }
        // Moved by hand: Safari leaves buttons out of the tab order by default.
        event.preventDefault();
        cycle(list, event.shiftKey);
        return;
      }
      if (event.ctrlKey || event.metaKey || event.altKey) return;
      const tag = event.target && event.target.tagName;
      const key = event.key;
      if (key !== 'f' && key !== 'F' && key !== 'i' && key !== 'I') stopSlides();
      if (key === 'Escape' && detailsOpen) toggleDetails();
      else if (key === 'Escape') close();
      else if ((key === 'i' || key === 'I') && view.manifest.details === true) toggleDetails();
      else if (key === 'ArrowLeft') go(-1);
      else if (key === 'ArrowRight') go(1);
      else if (key === 'Home') goTo(0);
      else if (key === 'End') goTo(order.length - 1);
      else if (key === ' ' && tag !== 'BUTTON' && tag !== 'VIDEO' && tag !== 'INPUT') {
        event.preventDefault();
        go(1);
      } else if (key === 'd' || key === 'D') downloadCurrent();
      else if (key === 'f' || key === 'F') toggleFull();
      else return;
      if (key !== ' ') event.preventDefault();
    });

    return {
      open,
      setItems,
      closed: () => box.hidden,
    };
  }

  // ---- video while it loads, through the service worker next to this page

  const streaming = (() => {
    const failed = new Set();
    let ready = false;
    let core = null;
    let view = null;
    const off = {
      usable: () => false,
      attach() {},
      watch() {},
      failed: () => true,
      url: () => '',
    };
    if (!('serviceWorker' in navigator) || !window.isSecureContext || SW_VERSION.startsWith('{')) return off;
    const workers = navigator.serviceWorker;

    function check() {
      const controller = workers.controller;
      if (!controller) return;
      const channel = new MessageChannel();
      channel.port1.onmessage = (event) => {
        ready = !!event.data && event.data.pong === SW_VERSION;
        channel.port1.close();
      };
      controller.postMessage({ ping: true }, [channel.port2]);
    }

    async function answer(message, port) {
      const i = message.item;
      const item = view && message.linkId === linkId ? view.itemOf(i) : null;
      if (!core || !item || !item.ranged) return port.postMessage({ error: 'none' });
      if (message.op === 'size') {
        const result = await core.call('rangeInfo', { i });
        if (result.status !== 'ok') {
          failed.add(i);
          return port.postMessage({ error: result.status });
        }
        const mime = (item.mime || '').startsWith('video/') ? item.mime : 'video/mp4';
        return port.postMessage({ size: item.size, piece: result.piece, mime });
      }
      if (message.op === 'read') {
        const result = await core.call('range', { i, start: message.start, end: message.end });
        if (result.status !== 'ok') {
          failed.add(i);
          return port.postMessage({ error: result.status });
        }
        const buffer = result.bytes.buffer;
        return port.postMessage({ bytes: buffer }, [buffer]);
      }
      port.postMessage({ error: 'none' });
    }

    workers.onmessage = (event) => {
      const message = event.data;
      const port = event.ports && event.ports[0];
      if (!port || !message || message.obscuraStream !== 1) return;
      answer(message, port).catch(() => port.postMessage({ error: 'failed' }));
    };
    workers.addEventListener('controllerchange', check);
    workers.register('./viewer-sw.js', { scope: './' }).then(check, () => {});
    check();

    return {
      usable: () => ready && !!workers.controller,
      attach(c, v) {
        core = c;
        view = v;
      },
      watch(i) { failed.delete(i); },
      failed: (i) => failed.has(i),
      url: (i) => './stream/' + linkId + '/' + i,
    };
  })();

  // ---- dialogs

  function dialog(label, onClose) {
    const overlay = el('div', 'modal');
    const sheet = el('div', 'sheet');
    sheet.setAttribute('role', 'dialog');
    sheet.setAttribute('aria-modal', 'true');
    sheet.setAttribute('aria-label', label);
    sheet.tabIndex = -1;
    const shut = iconButton('close', t.close, () => done(), 'sheet-close');
    sheet.append(shut);
    overlay.append(sheet);
    document.body.append(overlay);
    root.inert = true;
    const previous = document.activeElement;
    const onKey = (event) => {
      if (event.key === 'Escape') {
        event.preventDefault();
        done();
      } else if (event.key === 'Tab') {
        const list = [...sheet.querySelectorAll('button, input, a[href]')].filter((n) => !n.disabled && n.offsetParent !== null);
        if (list.length === 0) return;
        event.preventDefault();
        cycle(list, event.shiftKey);
      }
    };
    document.addEventListener('keydown', onKey, true);
    overlay.addEventListener('pointerdown', (event) => {
      if (event.target === overlay) done();
    });
    function done() {
      if (!overlay.isConnected) return;
      document.removeEventListener('keydown', onKey, true);
      overlay.remove();
      root.inert = false;
      if (onClose) onClose();
      if (previous && previous.isConnected) previous.focus();
    }
    requestAnimationFrame(() => sheet.focus());
    return { sheet, close: done };
  }

  function showQr(opener) {
    const { sheet } = dialog(t.qr);
    sheet.classList.add('qr-sheet');
    sheet.append(el('h2', null, t.qr));
    let code;
    try {
      code = qrCode(location.href);
    } catch (_) {
      return;
    }
    const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    const quiet = 4;
    svg.setAttribute('viewBox', -quiet + ' ' + -quiet + ' ' + (code.size + quiet * 2) + ' ' + (code.size + quiet * 2));
    svg.setAttribute('class', 'qr');
    svg.setAttribute('role', 'img');
    svg.setAttribute('aria-label', t.qr);
    svg.setAttribute('shape-rendering', 'crispEdges');
    const ground = document.createElementNS('http://www.w3.org/2000/svg', 'rect');
    ground.setAttribute('x', String(-quiet));
    ground.setAttribute('y', String(-quiet));
    ground.setAttribute('width', String(code.size + quiet * 2));
    ground.setAttribute('height', String(code.size + quiet * 2));
    ground.setAttribute('fill', '#fff');
    const path = document.createElementNS('http://www.w3.org/2000/svg', 'path');
    path.setAttribute('d', qrPath(code));
    path.setAttribute('fill', '#000');
    svg.append(ground, path);
    sheet.append(svg, el('p', null, t.qrLead));
    if (parseFragment() && parseFragment().salt) sheet.append(el('p', 'muted', t.qrPassword));
    void opener;
  }

  // ---- friends adding photos

  const MEDIA_NAME = /\.(jpe?g|jfif|png|gif|heic|heif|avif|webp|tiff?|bmp|dng|cr2|cr3|crw|nef|nrw|arw|srf|sr2|raf|orf|rw2|pef|srw|3fr|iiq|x3f|mp4|m4v|mov|qt|3gp|3g2|mkv|webm|avi|mts|m2ts|mpe?g)$/i;
  const VIDEO_NAME = /\.(mp4|m4v|mov|qt|3gp|3g2|mkv|webm|avi|mts|m2ts|mpe?g)$/i;
  const MIB = 1024 * 1024;

  // Whether the owner's app could take this. It reads the bytes in the end;
  // this only spares the visitor a wait for a sure no. A type the browser does
  // not know, as with HEIC or a raw file on some systems, counts by its name.
  function mediaFile(file) {
    const type = String(file.type || '').toLowerCase();
    if (/^(image|video)\//.test(type)) return true;
    return (!type || type === 'application/octet-stream') && MEDIA_NAME.test(file.name || '');
  }

  function isVideo(file) {
    return /^video\//i.test(file.type || '') || VIDEO_NAME.test(file.name || '');
  }

  // What the page will send for a file, as core seals it: magic, the sealed
  // key, the stream header, 4 KiB of metadata and a tag per MiB. Core checks it
  // again before sealing.
  function sealedSize(size) {
    return 5 + 80 + 24 + 4096 + 17 + size + Math.max(1, Math.ceil(size / MIB)) * 17;
  }

  // The id the owner's app keeps with the file once it is in, so this page can
  // tell its own photos in the album. A retry of the same file keeps it.
  function newUploadId() {
    const bytes = new Uint8Array(16);
    window.crypto.getRandomValues(bytes);
    return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
  }

  function withTimeout(promise, ms) {
    return Promise.race([promise, new Promise((_, reject) => setTimeout(() => reject(new Error('timeout')), ms))]);
  }

  // A JPEG of about 120 px on the long side for the list of what was sent, or ''
  // when this browser cannot draw the file, as Chrome cannot a HEIC.
  async function smallPicture(file) {
    const EDGE = 120;
    const url = URL.createObjectURL(file);
    try {
      let source;
      let w;
      let h;
      if (isVideo(file)) {
        const video = document.createElement('video');
        video.muted = true;
        video.playsInline = true;
        video.preload = 'auto';
        await withTimeout(new Promise((resolve, reject) => {
          video.onloadeddata = resolve;
          video.onerror = reject;
          video.src = url;
        }), 6000);
        // A frame is there to draw only once a seek has landed; Safari draws
        // black straight after loading.
        await withTimeout(new Promise((resolve) => {
          video.onseeked = resolve;
          video.currentTime = Math.min(0.1, (video.duration || 1) / 2);
        }), 3000).catch(() => {});
        source = video;
        w = video.videoWidth;
        h = video.videoHeight;
      } else {
        const img = new Image();
        img.decoding = 'async';
        await withTimeout(new Promise((resolve, reject) => {
          img.onload = resolve;
          img.onerror = reject;
          img.src = url;
        }), 10000);
        source = img;
        w = img.naturalWidth;
        h = img.naturalHeight;
      }
      if (!(w > 0 && h > 0)) return '';
      const scale = Math.min(1, EDGE / Math.max(w, h));
      const canvas = document.createElement('canvas');
      canvas.width = Math.max(1, Math.round(w * scale));
      canvas.height = Math.max(1, Math.round(h * scale));
      canvas.getContext('2d').drawImage(source, 0, 0, canvas.width, canvas.height);
      const data = canvas.toDataURL('image/jpeg', 0.7);
      return data.startsWith('data:image/jpeg') ? data : '';
    } catch (_) {
      return '';
    } finally {
      URL.revokeObjectURL(url);
    }
  }

  // ---- what this browser sent to this link: the upload's id, a small picture,
  // photo or video, and when. No name and nothing else. Only this browser has it.

  const SENT_MAX = 60;
  const SENT_CHARS = 300 * 1024;
  const SENT_DAYS = 30;
  const sentKey = (id) => 'obscura.sent.' + id;

  function readSent(id) {
    const raw = store.get('localStorage', sentKey(id));
    if (!raw) return [];
    try {
      const doc = JSON.parse(raw);
      if (!doc || doc.v !== 1 || !Array.isArray(doc.items)) return [];
      return doc.items
        .filter((e) => e && typeof e.id === 'string' && /^[0-9a-f]{32}$/.test(e.id) && validMs(e.ms))
        .map((e) => ({
          id: e.id,
          t: typeof e.t === 'string' && e.t.startsWith('data:image/jpeg;base64,') ? e.t : '',
          k: e.k === 'video' ? 'video' : 'image',
          ms: e.ms,
        }));
    } catch (_) {
      return [];
    }
  }

  // Oldest out first, past 60 or about 300 KB.
  function writeSent(id, items) {
    const list = items.slice(-SENT_MAX);
    let json = JSON.stringify({ v: 1, items: list });
    while (json.length > SENT_CHARS && list.length > 0) {
      list.shift();
      json = JSON.stringify({ v: 1, items: list });
    }
    store.set('localStorage', sentKey(id), list.length ? json : null);
    return list;
  }

  function forgetSent(id) {
    store.set('localStorage', sentKey(id), null);
  }

  // The upload sheet and the files in it. It outlives the sheet: closing it
  // while files go out lets them go on, and opening it again shows where they are.
  function uploader(core, view, hooks) {
    const entries = [];
    let phase = 'pick';
    let running = false;
    let ui = null;

    const sendable = () => entries.filter((e) => e.state === 'ready');
    const busy = (e) => e.state === 'queued' || e.state === 'sealing' || e.state === 'sending';
    const auto = () => !!(view.manifest.add && view.manifest.add.auto);

    function addFiles(files) {
      if (phase === 'done') reset();
      for (const file of files) {
        const e = { file, upload: newUploadId(), state: 'ready', reason: '', text: '', fraction: 0, xhr: null, url: null, thumb: null, row: null };
        const add = view.manifest.add;
        if (file.size === 0) refuse(e, t.emptyFile);
        else if (!mediaFile(file)) refuse(e, t.notMedia);
        else if (add && sealedSize(file.size) > add.maxBytes) refuse(e, t.uploadTooLarge(bytesText(add.maxBytes)));
        if (phase === 'sending' && e.state === 'ready') e.state = 'queued';
        entries.push(e);
      }
      render();
      if (phase === 'sending') pump();
    }

    function refuse(e, reason) {
      e.state = 'refused';
      e.reason = reason;
    }

    function drop(e) {
      const at = entries.indexOf(e);
      if (at >= 0) entries.splice(at, 1);
      if (e.url) URL.revokeObjectURL(e.url);
    }

    // What is done goes; what failed stays, to be tried again.
    function reset() {
      for (const e of [...entries]) {
        if (e.state === 'sent' || e.state === 'cancelled' || e.state === 'refused') drop(e);
        else if (e.state === 'failed') e.state = 'ready';
      }
      phase = 'pick';
    }

    function start() {
      const list = sendable();
      if (list.length === 0) return;
      for (const e of list) {
        e.state = 'queued';
        e.fraction = 0;
      }
      phase = 'sending';
      render();
      pump();
    }

    function retry(e) {
      e.state = 'queued';
      e.fraction = 0;
      e.reason = '';
      if (phase !== 'sending') phase = 'sending';
      render();
      pump();
    }

    function cancel(e) {
      const was = e.state;
      if (!busy(e)) return;
      e.state = 'cancelled';
      if (was === 'sealing') core.call('cancelSeal', { upload: e.upload });
      if (was === 'sending' && e.xhr) e.xhr.abort();
      update(e);
      settle();
    }

    function cancelAll() {
      for (const e of entries) cancel(e);
    }

    // The round is over once nothing waits or goes out.
    function settle() {
      if (phase === 'sending' && !entries.some(busy)) {
        phase = 'done';
        render();
      }
      hooks.progress(phase === 'sending' ? overall() : null);
    }

    async function pump() {
      if (running) return;
      running = true;
      try {
        for (;;) {
          const e = entries.find((x) => x.state === 'queued');
          if (!e) break;
          await sendOne(e);
        }
      } finally {
        running = false;
      }
      settle();
    }

    function fail(e, reason) {
      e.state = 'failed';
      e.reason = reason;
      e.fraction = 0;
      render();
    }

    async function sendOne(e) {
      const add = view.manifest.add;
      if (!add || add.untilMs <= Date.now()) return fail(e, t.addLate);
      e.state = 'sealing';
      e.fraction = 0;
      e.text = t.encrypting(0);
      update(e);
      const picture = smallPicture(e.file);
      const from = store.get('localStorage', 'obscura.from') || '';
      const sealed = await core.call('seal', { file: e.file, from, upload: e.upload }, (message) => {
        if (e.state !== 'sealing') return;
        const fraction = message.total > 0 ? message.done / message.total : 1;
        e.fraction = fraction * 0.3;
        e.text = t.encrypting(Math.floor(fraction * 100));
        update(e);
      });
      if (e.state === 'cancelled' || sealed.status === 'cancelled') {
        e.state = 'cancelled';
        return update(e);
      }
      if (sealed.status !== 'ok') {
        return fail(e, sealed.status === 'large'
          ? t.uploadTooLarge(bytesText(add.maxBytes))
          : sealed.status === 'late' || sealed.status === 'off' ? t.addLate : t.uploadFailed);
      }
      e.state = 'sending';
      e.text = t.sending(0);
      e.fraction = 0.3;
      update(e);
      const fields = view.manifest.add ? view.manifest.add.fields : add.fields;
      const ok = await post(fields, sealed.key, sealed.blob, (fraction) => {
        if (e.state !== 'sending') return;
        e.fraction = 0.3 + fraction * 0.7;
        e.text = t.sending(Math.floor(fraction * 100));
        update(e);
      }, (xhr) => { e.xhr = xhr; });
      e.xhr = null;
      if (e.state === 'cancelled') return update(e);
      if (!ok) return fail(e, t.uploadFailed);
      e.state = 'sent';
      e.fraction = 1;
      update(e);
      hooks.sent({ id: e.upload, t: await picture, k: isVideo(e.file) ? 'video' : 'image', ms: Date.now() });
    }

    // ---- the sheet

    function open(files) {
      if (!ui) build();
      if (files && files.length) addFiles(files);
      else render();
    }

    function build() {
      const { sheet, close } = dialog(t.addPhotos, () => {
        ui = null;
        if (phase === 'done') reset();
      });
      sheet.classList.add('add-sheet');
      const add = view.manifest.add;
      sheet.append(
        el('h2', null, t.addPhotos),
        el('p', null, t.addLead),
        el('p', 'muted', t.addDetail + ' ' + (add && add.auto ? t.nextAuto : t.nextReview)),
      );
      const nameLabel = el('label', 'field');
      nameLabel.append(el('span', null, t.yourName));
      const name = el('input');
      name.type = 'text';
      name.maxLength = 60;
      name.autocomplete = 'name';
      name.value = store.get('localStorage', 'obscura.from') || '';
      name.addEventListener('input', () => store.set('localStorage', 'obscura.from', name.value.trim() || null));
      nameLabel.append(name);

      const picker = el('input');
      picker.type = 'file';
      picker.multiple = true;
      picker.accept = 'image/*,video/*';
      picker.hidden = true;
      picker.addEventListener('change', () => {
        const files = [...picker.files];
        picker.value = '';
        if (files.length) addFiles(files);
      });
      const zone = el('div', 'drop' + (touch ? ' touchy' : ''));
      if (!touch) zone.append(el('p', null, t.dropHere));
      const choose = button('btn', t.chooseFiles, () => picker.click());
      choose.prepend(icon('plus'));
      zone.append(choose);
      zone.addEventListener('click', (event) => {
        if (event.target === zone || event.target.tagName === 'P') picker.click();
      });
      for (const type of ['dragenter', 'dragover']) {
        zone.addEventListener(type, () => zone.classList.add('over'));
      }
      for (const type of ['dragleave', 'drop']) {
        zone.addEventListener(type, () => zone.classList.remove('over'));
      }

      const list = el('ul', 'uploads');
      const total = el('div', 'up-total');
      const totalText = el('p', 'up-total-text');
      totalText.setAttribute('aria-live', 'polite');
      const track = el('div', 'progress-track');
      const bar = el('div', 'progress-bar');
      track.append(bar);
      total.append(totalText, track);
      const outcome = el('p', 'outcome');
      outcome.setAttribute('role', 'status');
      const foot = el('div', 'add-foot');
      sheet.append(nameLabel, picker, zone, list, total, outcome, foot);
      ui = { sheet, close, zone, list, total, totalText, bar, outcome, foot, picker };
    }

    function render() {
      hooks.progress(phase === 'sending' ? overall() : null);
      if (!ui) return;
      ui.zone.hidden = phase !== 'pick';
      ui.list.replaceChildren(...entries.map(rowOf));
      ui.total.hidden = phase !== 'sending';
      renderTotal();
      const sent = entries.filter((e) => e.state === 'sent').length;
      const failed = entries.filter((e) => e.state === 'failed').length;
      if (phase === 'done') {
        let text = sent > 0 ? (auto() ? t.doneAuto(sent) : t.doneReview(sent)) : t.doneNone;
        if (failed > 0) text += ' ' + t.someFailed(failed);
        ui.outcome.textContent = text;
      } else {
        ui.outcome.textContent = '';
      }
      const buttons = [];
      if (phase === 'pick') {
        const n = sendable().length;
        const send = button('btn primary', t.sendFiles(n), () => start());
        send.disabled = n === 0;
        buttons.push(send);
      } else if (phase === 'sending') {
        buttons.push(button('btn', t.cancelAll, () => cancelAll()));
      } else {
        buttons.push(button('btn', t.addMore, () => {
          reset();
          render();
          ui.picker.click();
        }));
        buttons.push(button('btn primary', t.close, () => ui.close()));
      }
      ui.foot.replaceChildren(...buttons);
    }

    function overall() {
      const counted = entries.filter((e) => e.state !== 'ready' && e.state !== 'refused' && e.state !== 'cancelled');
      const sent = counted.filter((e) => e.state === 'sent').length;
      const sum = counted.reduce((s, e) => s + (e.state === 'failed' ? 0 : e.fraction), 0);
      const fraction = counted.length ? sum / counted.length : 0;
      return { sent, total: counted.length, fraction, text: t.sentOf(sent, counted.length, Math.floor(fraction * 100)) };
    }

    function renderTotal() {
      if (!ui) return;
      const o = overall();
      ui.totalText.textContent = o.text;
      ui.bar.style.width = Math.round(o.fraction * 100) + '%';
    }

    function thumbOf(e) {
      if (e.thumb) return e.thumb;
      const box = el('span', 'up-thumb');
      box.setAttribute('aria-hidden', 'true');
      const ext = (/\.([A-Za-z0-9]{1,5})$/.exec(e.file.name || '') || [])[1] || '';
      const fallback = () => {
        box.classList.add('none');
        box.replaceChildren(el('span', 'up-ext', ext.toUpperCase() || '?'));
      };
      if (e.file.size === 0 || !mediaFile(e.file)) {
        fallback();
      } else {
        e.url = URL.createObjectURL(e.file);
        if (isVideo(e.file)) {
          const video = el('video');
          video.muted = true;
          video.playsInline = true;
          video.preload = 'metadata';
          video.addEventListener('error', fallback);
          video.src = e.url + '#t=0.1';
          box.append(video, el('span', 'up-play'));
        } else {
          const img = el('img');
          img.alt = '';
          img.decoding = 'async';
          img.loading = 'lazy';
          img.addEventListener('error', fallback);
          img.src = e.url;
          box.append(img);
        }
      }
      e.thumb = box;
      return box;
    }

    function rowOf(e) {
      const row = el('li');
      row.dataset.state = e.state;
      const main = el('span', 'up-main');
      const track = el('span', 'up-track');
      track.append(el('span', 'up-bar'));
      main.append(el('span', 'up-name', safeName(e.file.name, '…')), el('span', 'up-state'), track);
      const act = el('span', 'up-act');
      row.append(thumbOf(e), main, act);
      e.row = row;
      fillRow(e);
      return row;
    }

    function fillRow(e) {
      const row = e.row;
      if (!row) return;
      row.dataset.state = e.state;
      const state = row.querySelector('.up-state');
      state.textContent = {
        ready: bytesText(e.file.size),
        refused: e.reason,
        queued: t.queued,
        sealing: e.text,
        sending: e.text,
        sent: t.sent,
        failed: e.reason,
        cancelled: t.cancelled,
      }[e.state] || '';
      row.querySelector('.up-bar').style.width = (busy(e) ? Math.round(e.fraction * 100) : 0) + '%';
      const act = row.querySelector('.up-act');
      const name = safeName(e.file.name, '…');
      let action = null;
      if (phase === 'pick' && (e.state === 'ready' || e.state === 'refused')) {
        action = iconButton('close', t.remove + ': ' + name, () => {
          drop(e);
          render();
        });
      } else if (busy(e)) {
        action = iconButton('close', t.cancel + ': ' + name, () => cancel(e));
      } else if (e.state === 'failed' || e.state === 'cancelled') {
        action = iconButton('retry', t.retry + ': ' + name, () => retry(e));
      } else if (e.state === 'sent') {
        const done = el('span', 'up-done');
        done.append(icon('check'));
        action = done;
      }
      if (act.firstChild && action && act.firstChild.className === action.className &&
          act.firstChild.getAttribute('aria-label') === action.getAttribute('aria-label')) return;
      act.replaceChildren(...(action ? [action] : []));
    }

    function update(e) {
      fillRow(e);
      renderTotal();
      hooks.progress(phase === 'sending' ? overall() : null);
    }

    return {
      open,
      isOpen: () => !!ui,
    };
  }

  // An S3 POST of the policy the owner signed: its fields first, the file last,
  // to the bucket the page itself came from. The part's file name says nothing.
  function post(fields, key, blob, onProgress, onStart) {
    return new Promise((resolve) => {
      const form = new FormData();
      form.append('key', key);
      for (const [name, value] of fields) form.append(name, value);
      form.append('file', blob, 'blob');
      const xhr = new XMLHttpRequest();
      xhr.open('POST', new URL('../', location.href).href);
      xhr.upload.onprogress = (event) => {
        if (event.lengthComputable && event.total > 0) onProgress(event.loaded / event.total);
      };
      xhr.onload = () => resolve(xhr.status >= 200 && xhr.status < 300);
      xhr.onerror = () => resolve(false);
      xhr.onabort = () => resolve(false);
      if (onStart) onStart(xhr);
      xhr.send(form);
    });
  }

  // ---- a date scrubber for a long link

  function scrubberFor(tilesNow) {
    const node = el('div', 'scrub' + (touch ? ' touchy' : ''));
    node.setAttribute('role', 'slider');
    node.setAttribute('aria-label', t.scrubber);
    node.setAttribute('aria-orientation', 'vertical');
    node.setAttribute('aria-valuemin', '0');
    node.setAttribute('aria-valuemax', '100');
    node.tabIndex = 0;
    const years = el('div', 'scrub-years');
    years.setAttribute('aria-hidden', 'true');
    const thumb = el('div', 'scrub-thumb');
    const bubble = el('div', 'scrub-bubble');
    bubble.setAttribute('aria-hidden', 'true');
    node.append(years, thumb, bubble);
    let marks = [];
    let dragging = false;
    let hideTimer = 0;

    const scrollable = () => Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
    const railTop = () => (touch ? 8 : 12);
    const railHeight = () => window.innerHeight - railTop() * 2;

    function measure() {
      const seen = new Set();
      marks = [];
      for (const { tile, ms } of tilesNow()) {
        const top = Math.round(tile.getBoundingClientRect().top + window.scrollY);
        if (seen.has(top)) continue;
        seen.add(top);
        marks.push({ top, ms });
      }
      years.replaceChildren();
      let lastYear = null;
      for (const mark of marks) {
        if (!validMs(mark.ms)) continue;
        const year = new Date(mark.ms).getFullYear();
        if (year === lastYear) continue;
        lastYear = year;
        const label = el('span', null, yearFormat.format(new Date(mark.ms)));
        label.style.top = Math.min(100, mark.top / (scrollable() + window.innerHeight) * 100) + '%';
        years.append(label);
      }
    }

    function dateAt(y) {
      let found = null;
      for (const mark of marks) {
        if (mark.top > y) break;
        found = mark;
      }
      if (!found) found = marks[0];
      return found && validMs(found.ms) ? monthFormat.format(new Date(found.ms)) : '';
    }

    function show() {
      const fraction = Math.min(1, Math.max(0, window.scrollY / scrollable()));
      thumb.style.top = railTop() + fraction * (railHeight() - thumb.offsetHeight) + 'px';
      const label = dateAt(window.scrollY + window.innerHeight * 0.3);
      node.setAttribute('aria-valuenow', String(Math.round(fraction * 100)));
      node.setAttribute('aria-valuetext', label);
      if (dragging) {
        bubble.textContent = label;
        bubble.style.top = thumb.style.top;
      }
    }

    function seek(clientY) {
      const fraction = Math.min(1, Math.max(0, (clientY - railTop()) / railHeight()));
      window.scrollTo(0, fraction * scrollable());
      show();
    }

    function wake() {
      node.classList.add('on');
      clearTimeout(hideTimer);
      hideTimer = setTimeout(() => {
        if (!dragging) node.classList.remove('on');
      }, 1500);
    }

    window.addEventListener('scroll', () => {
      show();
      if (touch) wake();
    }, { passive: true });
    window.addEventListener('resize', () => {
      measure();
      show();
    });

    const grab = touch ? thumb : node;
    grab.addEventListener('pointerdown', (event) => {
      if (event.pointerType === 'mouse' && event.button !== 0) return;
      event.preventDefault();
      if (marks.length === 0) measure();
      dragging = true;
      node.classList.add('dragging', 'on');
      grab.setPointerCapture(event.pointerId);
      if (!touch) seek(event.clientY);
      show();
    });
    grab.addEventListener('pointermove', (event) => {
      if (dragging) seek(event.clientY);
    });
    const release = () => {
      dragging = false;
      node.classList.remove('dragging');
      wake();
    };
    grab.addEventListener('pointerup', release);
    grab.addEventListener('pointercancel', release);
    if (!touch) {
      node.addEventListener('pointermove', (event) => {
        if (dragging) return;
        if (marks.length === 0) measure();
        bubble.textContent = dateAt((event.clientY - railTop()) / railHeight() * scrollable() + window.innerHeight * 0.3);
        bubble.style.top = event.clientY - 14 + 'px';
      });
    }
    node.addEventListener('keydown', (event) => {
      const step = { ArrowDown: 0.02, ArrowUp: -0.02, PageDown: 0.1, PageUp: -0.1 }[event.key];
      if (step === undefined && event.key !== 'Home' && event.key !== 'End') return;
      event.preventDefault();
      const fraction = event.key === 'Home' ? 0 : event.key === 'End' ? 1
        : Math.min(1, Math.max(0, window.scrollY / scrollable() + step));
      window.scrollTo(0, fraction * scrollable());
    });

    return {
      node,
      refresh() {
        requestAnimationFrame(() => {
          measure();
          show();
        });
      },
    };
  }

  // ---- QR code

  // ISO/IEC 18004: byte mode, UTF-8, EC level M, versions 1-15.
  function qrCode(text) {
    const bytes = new TextEncoder().encode(text), L = bytes.length;
    // Level M per version: data codewords, EC codewords per block, blocks.
    const CAP = [16, 28, 44, 64, 86, 108, 124, 154, 182, 216, 254, 290, 334, 365, 415];
    const EC = [10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24];
    const NB = [1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10];
    // Mode and count take 12 bits below version 10, 20 from there.
    let v = 1;
    while (L + (v < 10 ? 2 : 3) > CAP[v - 1]) if (++v > 15) throw new RangeError('QR: text too long');
    const cap = CAP[v - 1], ec = EC[v - 1], nb = NB[v - 1];

    // 0100, count, data: an odd number of nibbles, so one 0 nibble terminates and pads.
    const nib = [4], data = [];
    for (let s = v < 10 ? 4 : 12; s >= 0; s -= 4) nib.push(L >> s & 15);
    for (const b of bytes) nib.push(b >> 4, b & 15);
    nib.push(0);
    for (let i = 0; i < nib.length; i += 2) data.push(nib[i] << 4 | nib[i + 1]);
    for (let p = 0xEC; data.length < cap; p ^= 0xEC ^ 0x11) data.push(p);

    // Reed-Solomon over GF(256) mod 0x11D.
    const mul = (x, y) => {
      let z = 0;
      for (let i = 7; i >= 0; i--) z = (z << 1 ^ (z >> 7) * 0x11D) ^ (y >> i & 1) * x;
      return z;
    };
    const gen = [...Array(ec - 1).fill(0), 1];
    for (let i = 0, r = 1; i < ec; i++, r = mul(r, 2))
      for (let j = 0; j < ec; j++) gen[j] = mul(gen[j], r) ^ (gen[j + 1] || 0);
    // Short blocks first, long ones hold one more data codeword; then interleave.
    const short = nb - cap % nb, sl = cap / nb | 0, blocks = [], cw = [];
    for (let i = 0, k = 0; i < nb; i++) {
      const d = data.slice(k, k += sl + (i >= short)), e = Array(ec).fill(0);
      for (const b of d) {
        const f = b ^ e.shift();
        e.push(0);
        for (let j = 0; j < ec; j++) e[j] ^= mul(gen[j], f);
      }
      blocks.push([d, e]);
    }
    for (let i = 0; i <= sl; i++) for (const [d] of blocks) if (i < d.length) cw.push(d[i]);
    for (let i = 0; i < ec; i++) for (const [, e] of blocks) cw.push(e[i]);

    const n = v * 4 + 17, m = new Uint8Array(n * n), fn = new Uint8Array(n * n);
    const set = (x, y, d) => { m[y * n + x] = d; fn[y * n + x] = 1; };
    // Bit r of `rings`: colour at Chebyshev distance r from the centre.
    const square = (cx, cy, R, rings) => {
      for (let y = cy - R; y <= cy + R; y++)
        for (let x = cx - R; x <= cx + R; x++)
          if (x >= 0 && y >= 0 && x < n && y < n)
            set(x, y, rings >> Math.max(Math.abs(x - cx), Math.abs(y - cy)) & 1);
    };
    for (const [x, y] of [[3, 3], [n - 4, 3], [3, n - 4]]) square(x, y, 4, 0b1011); // finder, separator
    if (v > 1) {
      const a = (v / 7 | 0) + 2, step = Math.ceil((v * 4 + 4) / (a * 2 - 2)) * 2, pos = [6];
      for (let p = n - 7; pos.length < a; p -= step) pos.splice(1, 0, p);
      for (const y of pos) for (const x of pos) if (!fn[y * n + x]) square(x, y, 2, 0b101);
    }
    for (let i = 8; i < n - 8; i++) { set(i, 6, 1 - i % 2); set(6, i, 1 - i % 2); }
    const bch = (d, deg, poly) => {
      let r = d;
      for (let i = 0; i < deg; i++) r = r << 1 ^ (r >> deg - 1) * poly;
      return d << deg | r;
    };
    // Format info: level M (00) + mask, both copies, then the dark module.
    const format = k => {
      for (let i = 0, b = bch(k, 10, 0x537) ^ 0x5412; i < 15; i++) {
        set(8, i < 6 ? i : i < 8 ? i + 1 : n - 15 + i, b >> i & 1);
        set(i < 8 ? n - 1 - i : i < 9 ? 7 : 14 - i, 8, b >> i & 1);
      }
      set(8, n - 8, 1);
    };
    format(0);
    if (v > 6)
      for (let i = 0, b = bch(v, 12, 0x1F25); i < 18; i++) {
        set(n - 11 + i % 3, i / 3 | 0, b >> i & 1);
        set(i / 3 | 0, n - 11 + i % 3, b >> i & 1);
      }
    // Zigzag up and down column pairs from the right, skipping column 6.
    for (let right = n - 1, k = 0; right > 0; right -= 2) {
      if (right === 6) right = 5;
      for (let i = 0; i < n; i++)
        for (let j = 0; j < 2; j++) {
          const x = right - j, y = (right + 1) & 2 ? i : n - 1 - i;
          if (!fn[y * n + x] && k < cw.length * 8) m[y * n + x] = cw[k >> 3] >> (7 - (k++ & 7)) & 1;
        }
    }

    // Mask k flips data modules where its expression is 0.
    const cond = (x, y) => [(x + y) % 2, y % 2, x % 3, (x + y) % 3, ((y >> 1) + (x / 3 | 0)) % 2,
      x * y % 2 + x * y % 3, (x * y % 2 + x * y % 3) % 2, ((x + y) % 2 + x * y % 3) % 2];
    const mask = k => {
      for (let i = 0; i < n * n; i++) if (!fn[i] && !cond(i % n, i / n | 0)[k]) m[i] ^= 1;
      format(k);
    };
    // N3 looks inside the symbol only, N4 rounds like the qrcode npm package.
    const penalty = () => {
      let p = 0, dark = 0;
      for (let i = 0; i < n; i++)
        for (const [o, st] of [[i * n, 1], [i, n]]) { // row i, column i
          const s = Array.from({ length: n }, (_, j) => m[o + j * st]).join('');
          for (const r of s.match(/0{5,}|1{5,}/g) || []) p += r.length - 2;
          p += (s.match(/(?=00001011101|10111010000)/g) || []).length * 40;
        }
      for (let i = 0; i < n * n; i++) {
        dark += m[i];
        if (i % n < n - 1 && i < n * n - n && (m[i] + m[i + 1] + m[i + n] + m[i + n + 1]) % 4 === 0) p += 3;
      }
      return p + Math.abs(Math.ceil(dark * 20 / (n * n)) - 10) * 10;
    };
    let best = 0;
    for (let k = 0, low = Infinity; k < 8; k++) {
      mask(k);
      const p = penalty();
      if (p < low) { low = p; best = k; }
      mask(k);
    }
    mask(best);
    return { size: n, dark: m };
  }

  // SVG path in module units, one rectangle per horizontal run.
  function qrPath({ size: n, dark }) {
    let d = '';
    for (let y = 0; y < n; y++)
      dark.subarray(y * n, y * n + n).join('').replace(/1+/g, (r, x) => {
        d += `M${x} ${y}h${r.length}v1h-${r.length}z`;
      });
    return d;
  }

  // ---- start

  const core = startCore();
  setTimeout(() => {
    if (!root.firstChild) notice(t.opening);
  }, 500);
  core.ready.then(() => load(core), () => notice(t.failed));
  window.addEventListener('hashchange', () => location.reload());
})();

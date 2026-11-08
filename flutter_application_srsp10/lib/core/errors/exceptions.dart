// Базовое исключение доменной области приложения TaskFlow
abstract class TaskFlowException implements Exception { // Корневой интерфейс пользовательских исключений
  final String message;                                  // Понятное пользователю описание возникшей ошибки

  const TaskFlowException(this.message);                 // Конструктор базового исключения

  @override                                              // Строковое представление для логирования и отладки
  String toString() => message;                          // Возврат текста сообщения
}                                                        // Конец TaskFlowException

// Исключение при попытке удалить пользователя с незавершенными задачами
class UserHasActiveTasksException extends TaskFlowException { // Выбрасывается при нарушении целостности пользователей
  UserHasActiveTasksException([                          // Конструктор с текстом ошибки по умолчанию
    super.message = 'Невозможно удалить пользователя, так как за ним закреплены незавершённые задачи.', // Текст ошибки
  ]);                                                    // Завершение конструктора
}                                                        // Конец UserHasActiveTasksException

// Исключение при нарушении уникальности адреса электронной почты
class DuplicateEmailException extends TaskFlowException { // Выбрасывается при повторном email
  DuplicateEmailException([                              // Конструктор с текстом ошибки
    super.message = 'Пользователь с таким email уже зарегистрирован в системе.', // Описание ошибки уникальности
  ]);                                                    // Завершение конструктора
}                                                        // Конец DuplicateEmailException

// Исключение при попытке добавить одного пользователя дважды в один проект
class DuplicateProjectMemberException extends TaskFlowException { // Выбрасывается при дублировании участника
  DuplicateProjectMemberException([                      // Конструктор с пояснением
    super.message = 'Данный пользователь уже является участником этого проекта.', // Текст ошибки
  ]);                                                    // Завершение конструктора
}                                                        // Конец DuplicateProjectMemberException

// Исключение при попытке назначить исполнителем пользователя вне проекта
class AssigneeNotInProjectException extends TaskFlowException { // Выбрасывается при некорректном исполнителе
  AssigneeNotInProjectException([                        // Конструктор исключения проверки участника
    super.message = 'Исполнителем задачи может быть только участник соответствующего проекта.', // Текст ошибки
  ]);                                                    // Завершение конструктора
}                                                        // Конец AssigneeNotInProjectException

// Исключение при попытке создать задачу без привязки к проекту
class TaskWithoutProjectException extends TaskFlowException { // Выбрасывается при отсутствии проекта
  TaskWithoutProjectException([                          // Конструктор исключения отсутствия проекта
    super.message = 'Создание задачи невозможно без привязки к существующему проекту.', // Текст ошибки
  ]);                                                    // Завершение конструктора
}                                                        // Конец TaskWithoutProjectException

// Исключение при добавлении комментария к несуществующей задаче
class CommentNonExistentTaskException extends TaskFlowException { // Выбрасывается при неверном ID задачи
  CommentNonExistentTaskException([                      // Конструктор с пояснением
    super.message = 'Невозможно добавить комментарий: указанная задача не найдена.', // Текст ошибки
  ]);                                                    // Завершение конструктора
}                                                        // Конец CommentNonExistentTaskException

// Исключение при попытке удалить чужой комментарий
class UnauthorizedCommentDeleteException extends TaskFlowException { // Выбрасывается при нарушении прав автора
  UnauthorizedCommentDeleteException([                   // Конструктор исключения авторизации удаления
    super.message = 'Удалять комментарий разрешено только его автору.', // Текст ошибки прав доступа
  ]);                                                    // Завершение конструктора
}                                                        // Конец UnauthorizedCommentDeleteException

// Исключение при превышении лимита задач на одну дату дедлайна
class AssigneeTaskLimitExceededException extends TaskFlowException { // Выбрасывается при превышении лимита 3 задач
  AssigneeTaskLimitExceededException([                   // Конструктор исключения лимита задач
    super.message = 'У исполнителя уже есть 3 незавершённые задачи с этой датой дедлайна. Назначение отклонено.', // Текст ошибки
  ]);                                                    // Завершение конструктора
}                                                        // Конец AssigneeTaskLimitExceededException

// Исключение при отсутствии доступных действий для отмены (Undo)
class NoHistoryToUndoException extends TaskFlowException { // Выбрасывается при невозможности отката статуса
  NoHistoryToUndoException([                             // Конструктор исключения истории отката
    super.message = 'Нет предыдущих изменений статуса для отмены.', // Текст ошибки отмены
  ]);                                                    // Завершение конструктора
}                                                        // Конец NoHistoryToUndoException

import type { QuestionAssignment } from '../../domain/question-assignment';
import type { coupleQuestions } from '../../../app/schema';

export class QuestionAssignmentMapper {
  static toEntity(
    assignment: QuestionAssignment,
  ): typeof coupleQuestions.$inferInsert {
    return {
      id: assignment.id,
      coupleId: assignment.coupleId,
      number: assignment.number,
      questionId: assignment.questionId,
      assignedOn: assignment.assignedOn,
    };
  }
}

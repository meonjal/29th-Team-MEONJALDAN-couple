export type AssignedQuestionRef = { number: number; seq: number };
export type QuestionCandidate = { id: string; seq: number; content: string };

export type AssignNextQuestionProps = {
  id: string;
  coupleId: string;
  assignedOn: string;
  previous: AssignedQuestionRef | null;
  next: QuestionCandidate;
};

export type QuestionAssignmentProps = {
  id: string;
  coupleId: string;
  number: number;
  questionId: string;
  assignedOn: string;
};

export type Post = {
  id: string;
  authorId?: string;
  isAnonymous?: boolean;

  author: {
    name: string;
    major: string;
    year: string;
    avatar: string;
  };

  category: string;
  title: string;
  content: string;
  image?: string;
  time: string;
  upvotes: number;
  comments: number;
};
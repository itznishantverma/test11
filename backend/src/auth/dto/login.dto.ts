import { IsString, IsNotEmpty } from 'class-validator';

export class LoginDto {
  @IsString()
  @IsNotEmpty()
  unique_id: string;

  @IsString()
  @IsNotEmpty()
  password: string;
}

export interface AuthResponseDto {
  access_token: string;
  user: {
    id: string;
    unique_id: string;
    name: string;
    email: string;
    roles: any[];
    status: string;
  };
}

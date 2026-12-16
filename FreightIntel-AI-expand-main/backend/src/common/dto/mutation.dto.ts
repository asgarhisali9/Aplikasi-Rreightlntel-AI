import {
  IsBoolean,
  IsEmail,
  IsIn,
  IsISO8601,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';

export class CreateShipmentDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  customerName!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(80)
  type!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  origin!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  destination!: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  container?: string;

  @IsOptional()
  @IsString()
  @MaxLength(50)
  etd?: string;

  @IsOptional()
  @IsString()
  @MaxLength(50)
  eta?: string;
}

export class UpdateShipmentDto {
  @IsOptional()
  @IsString()
  @MaxLength(150)
  client?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  origin?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  destination?: string;

  @IsOptional()
  @IsString()
  @MaxLength(300)
  route?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  type?: string;

  @IsOptional()
  @IsIn(['Booking', 'In Transit', 'Arrived', 'Customs', 'Delivered', 'Completed'])
  status?: string;

  @IsOptional()
  @IsBoolean()
  arsip?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  container?: string;

  @IsOptional()
  @IsString()
  @MaxLength(50)
  etd?: string;

  @IsOptional()
  @IsString()
  @MaxLength(50)
  eta?: string;
}

export class CreateInvoiceDto {
  @IsIn(['revenue', 'cost'])
  type!: 'revenue' | 'cost';

  @IsOptional()
  @IsString()
  @MaxLength(100)
  invoiceNo?: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  counterparty!: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  shipmentNo?: string | null;

  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  category!: string;

  @IsOptional()
  @IsISO8601()
  invoiceDate?: string;

  @IsOptional()
  @IsIn(['IDR', 'USD', 'SGD'])
  currency?: string;

  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 2 })
  @Min(0.000001)
  exchangeRate?: number;

  @IsNumber({ maxDecimalPlaces: 6 })
  @Min(0)
  dppJt!: number;

  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 6 })
  @Min(0)
  ppnJt?: number;

  @IsOptional()
  @IsBoolean()
  paid?: boolean;
}

export class RecordPaymentDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  invoiceNo!: string;

  @IsNumber({ maxDecimalPlaces: 6 })
  @Min(0.000001)
  addJt!: number;
}

export class UpdateCompanyDto {
  @IsOptional()
  @IsString()
  @MaxLength(150)
  name?: string;

  @IsOptional()
  @IsString()
  @MaxLength(50)
  npwp?: string;

  @IsOptional()
  @IsString()
  @MaxLength(300)
  address?: string;

  @IsOptional()
  @IsIn(['IDR', 'USD', 'SGD'])
  baseCurrency?: string;

  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 2 })
  @Min(0)
  vatRate?: number;
}

export class CreateBranchDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  name!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  city!: string;
}

export class InviteUserDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  name!: string;

  @IsEmail()
  @MaxLength(150)
  email!: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  roleName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  branchName?: string;
}

export class CreateCustomFieldDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  name!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  targetModule!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(80)
  fieldType!: string;

  @IsOptional()
  @IsBoolean()
  isRequired?: boolean;
}

export class ActivateUserDto {
  @IsEmail()
  email!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  token!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  password!: string;
}

export class RequestPasswordResetDto {
  @IsEmail()
  email!: string;
}

export class ConfirmPasswordResetDto {
  @IsEmail()
  email!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  token!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  password!: string;
}

export class RefreshTokenDto {
  @IsString()
  @IsNotEmpty()
  refreshToken!: string;
}

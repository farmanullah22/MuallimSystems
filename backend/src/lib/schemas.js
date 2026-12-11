import { z } from 'zod';

const parseDate = (value) => {
  const date = value instanceof Date ? value : new Date(value);
  return Number.isNaN(date.getTime()) ? null : date;
};

export const dateField = z
  .union([z.string(), z.date()])
  .refine((value) => parseDate(value) !== null, { message: 'Invalid date.' })
  .transform((value) => parseDate(value).toISOString());

export const optionalDateField = z
  .union([z.string(), z.date()])
  .refine((value) => parseDate(value) !== null, { message: 'Invalid date.' })
  .transform((value) => parseDate(value).toISOString())
  .optional();

export const nullableDateField = z
  .union([z.string(), z.date(), z.null()])
  .refine((value) => value === null || parseDate(value) !== null, { message: 'Invalid date.' })
  .transform((value) => (value === null ? null : parseDate(value).toISOString()))
  .optional();

export const numberField = z.coerce.number().finite();
export const positiveNumberField = z.coerce.number().finite().positive();
export const nonNegativeNumberField = z.coerce.number().finite().nonnegative();

export const textField = z.string().trim();
export const optionalTextField = z.string().trim().optional();
export const nullableTextField = z.string().trim().nullable().optional();
export const booleanField = z.boolean();
export const optionalBooleanField = z.boolean().optional();
export const stringListField = z.array(z.string()).optional();

export const moneyFields = {
  amount: positiveNumberField,
  currency: z.string().trim().min(1).optional(),
  date: optionalDateField,
  paymentMethod: z.string().trim().optional(),
  exchangeRate: z.coerce.number().finite().optional(),
  baseCurrency: z.string().trim().optional(),
  baseAmount: z.coerce.number().finite().optional(),
};

export const timestampFields = {
  createdAt: optionalDateField,
  updatedAt: optionalDateField,
};

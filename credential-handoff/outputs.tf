output "path" {
  description = "SSM path that holds the domain's parameters."
  value       = local.path
}

output "parameter_names" {
  description = "Full names of the parameters."
  value       = sort([for p in aws_ssm_parameter.this : p.name])
}
